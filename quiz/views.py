import json

from django.conf import settings
from django.contrib import messages
from django.contrib.auth.decorators import login_required
from django.db.models import Count, Q
from django.http import Http404, JsonResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.urls import reverse
from django.views.decorators.http import require_POST

from api.models import AppRelease
from results import services
from results.models import Exam

from . import library, signs
from .models import Question, QuestionReport, Theme, Topic


def home(request):
    topics = list(
        Topic.objects.annotate(question_count=Count("questions", filter=Q(questions__is_active=True)))
        .filter(question_count__gt=0)
        .order_by("order", "name")
        .only("id", "name", "slug", "order")
    )
    question_count = Question.objects.filter(is_active=True).count()
    dashboard = None
    if request.user.is_authenticated:
        progress = services.topic_progress(request.user, topics)
        for topic in topics:
            topic.progress = progress[topic.pk]
        dashboard = {
            "daily": services.daily_progress(request.user),
            "mistakes_count": len(services.mistake_question_ids(request.user)),
            "current": services.current_session(request.user),
            "overall": services.overall_progress(request.user, total=question_count),
            "goal_choices": request.user.DAILY_GOAL_CHOICES,
            "tickets": services.ticket_progress(request.user, topics),
            "saved_count": request.user.saved_questions.filter(question__is_active=True).count(),
            "answers": services.answer_summary(request.user, topics),
            "recent_exams": services.recent_results(request.user),
        }
        dashboard["other_current"] = _other_current(dashboard["current"], dashboard["tickets"]["next"])
    return render(request, "quiz/home.html", {
        "dashboard": dashboard,
        "topics": topics,
        "question_count": question_count,
        "topic_count": len(topics),
        "exam_question_count": settings.EXAM_QUESTION_COUNT,
        "exam_minutes": settings.EXAM_DURATION_SECONDS // 60,
        "exam_max_mistakes": settings.EXAM_MAX_MISTAKES,
        "app_release": _latest_app_release(),
    })


def _other_current(current, next_ticket):
    """Hero'dagi bilet sessiyasidan boshqa ochiq sessiya (imtihon, xatolar yoki boshqa bilet) — alohida qator uchun."""
    if current is None:
        return None
    session = (next_ticket or {}).get("session")
    if session and session["id"] == current.pk:
        return None
    return current


def _latest_app_release():
    """Eng so'nggi APK (fayli diskda bo'lsa) — hajmi `size` atributida; bo'lmasa None."""
    release = AppRelease.objects.first()
    if release is None:
        return None
    try:
        release.size = release.apk.size
    except (FileNotFoundError, ValueError):
        return None
    return release


def app_download(request):
    """Doimiy havola: eng so'nggi Android APK'ga yo'naltiradi (bosh sahifadagi "Yuklab olish")."""
    release = AppRelease.objects.first()
    if release is None:
        raise Http404("Ilova hali e'lon qilinmagan")
    return redirect(release.apk.url)


@login_required
def topic_list(request):
    topics = Topic.objects.annotate(
        question_count=Count("questions", filter=Q(questions__is_active=True))
    ).order_by("order", "name")
    progress = services.topic_progress(request.user)
    topics = list(topics)
    for topic in topics:
        topic.progress = progress.get(topic.pk, 0)
    total_questions = sum(t.question_count for t in topics)
    solved = sum(round(t.progress * t.question_count / 100) for t in topics)
    return render(request, "quiz/topic_list.html", {
        "topics": topics,
        "total_questions": total_questions,
        "solved_questions": solved,
        "overall_progress": round(solved * 100 / total_questions) if total_questions else 0,
        "weakest_topics": services.user_stats(request.user)["weakest_topics"],
    })


def sign_list(request):
    """Yo'l belgilari ma'lumotnomasi — kirmaganlarga ham ochiq."""
    practice = Theme.objects.filter(slug=signs.PRACTICE_THEME, questions__is_active=True).exists()
    return render(request, "quiz/sign_list.html", {
        "groups": signs.groups(),
        "practice_theme": signs.PRACTICE_THEME if practice else "",
    })


def sign_credits(request):
    return render(request, "quiz/sign_credits.html", {"credits": signs.credits()})


@login_required
def theme_list(request):
    return render(request, "quiz/theme_list.html", {"themes": services.theme_progress(request.user)})


@login_required
@require_POST
def theme_start(request, slug):
    try:
        exam = services.start_theme(request.user, get_object_or_404(Theme, slug=slug))
    except services.ExamError as e:
        messages.warning(request, str(e))
        return redirect("theme_list")
    return redirect("practice", pk=exam.pk)


@login_required
@require_POST
def practice_start(request, slug):
    topic = get_object_or_404(Topic, slug=slug)
    try:
        exam = services.start_practice(request.user, topic)
    except services.ExamError as e:
        messages.warning(request, str(e))
        return redirect("topic_list")
    return redirect("practice", pk=exam.pk)


@login_required
@require_POST
def mistakes_start(request):
    try:
        exam = services.start_mistakes(request.user)
    except services.ExamError as e:
        messages.info(request, str(e))
        return redirect("home")
    return redirect("practice", pk=exam.pk)


@login_required
@require_POST
def set_daily_goal(request):
    try:
        goal = int(request.POST.get("daily_goal", ""))
    except ValueError:
        goal = None
    if goal not in dict(request.user.DAILY_GOAL_CHOICES):
        messages.warning(request, "Kunlik maqsad notoʻgʻri.")
    else:
        request.user.daily_goal = goal
        request.user.save(update_fields=["daily_goal"])
        messages.success(request, f"Kunlik maqsad: {goal} ta savol.")
    if request.POST.get("next") == "settings":
        return redirect("account_settings")
    return redirect("home")


def _session_items(exam):
    items = list(exam.items.select_related("question").prefetch_related("question__answers"))
    saved = library.saved_ids(exam.user)
    for item in items:
        item.question.is_saved = item.question_id in saved
    return items


@login_required
def saved_list(request):
    return render(request, "quiz/saved.html", {
        "questions": library.saved_questions(request.user),
        "answers_hidden": library.has_open_exam(request.user),
        "report_reasons": QuestionReport.REASON_CHOICES,
    })


@login_required
@require_POST
def saved_start(request):
    try:
        exam = services.start_saved(request.user)
    except services.ExamError as e:
        messages.info(request, str(e))
        return redirect("saved_list")
    return redirect("practice", pk=exam.pk)


@login_required
def question_search(request):
    query = request.GET.get("q", "").strip()[:200]
    questions, total = library.search(request.user, query)
    return render(request, "quiz/search.html", {
        "query": query,
        "questions": questions,
        "total": total,
        "answers_hidden": library.has_open_exam(request.user),
        "report_reasons": QuestionReport.REASON_CHOICES,
    })


def _json_body(request):
    try:
        data = json.loads(request.body or b"{}")
    except ValueError:
        return {}
    return data if isinstance(data, dict) else {}


@login_required
@require_POST
def question_save(request, pk):
    value = _json_body(request).get("saved")
    if not isinstance(value, bool):
        return JsonResponse({"ok": False, "error": "Soʻrov notoʻgʻri."}, status=400)
    library.set_saved(request.user, get_object_or_404(Question, pk=pk), value)
    return JsonResponse({"ok": True, "is_saved": value})


@login_required
@require_POST
def question_report(request, pk):
    data = _json_body(request)
    try:
        library.report(request.user, get_object_or_404(Question, pk=pk), data.get("reason"), data.get("comment"))
    except services.ExamError as e:
        return JsonResponse({"ok": False, "error": str(e)}, status=400)
    return JsonResponse({"ok": True})


@login_required
def practice(request, pk):
    exam = get_object_or_404(Exam.objects.select_related("topic", "theme"), pk=pk, user=request.user, mode__in=Exam.PRACTICE_MODES)
    if not exam.is_in_progress:
        return redirect("result", pk=exam.pk)
    items = _session_items(exam)
    answered = sum(1 for i in items if i.selected_answer_id)
    return render(request, "quiz/practice.html", {
        "exam": exam,
        "title": exam.subject_name or exam.get_mode_display(),
        "items": items,
        "answered_count": answered,
        "report_reasons": QuestionReport.REASON_CHOICES,
        "correct_count": sum(1 for i in items if i.is_correct),
        "start_index": next((n for n, i in enumerate(items) if not i.selected_answer_id), 0),
    })


@login_required
@require_POST
def exam_answer(request, pk):
    exam = get_object_or_404(Exam, pk=pk, user=request.user)
    try:
        payload = json.loads(request.body or b"{}")
        question_id = int(payload["question_id"])
        answer_id = int(payload["answer_id"])
    except (ValueError, KeyError, TypeError):
        return JsonResponse({"ok": False, "error": "Soʻrov notoʻgʻri."}, status=400)

    try:
        item = services.save_answer(exam, question_id, answer_id, user=request.user)
    except services.ExamExpired as e:
        return JsonResponse(
            {"ok": False, "expired": True, "error": str(e), "redirect": reverse("result", args=[exam.pk])},
            status=409,
        )
    except services.ExamError as e:
        return JsonResponse({"ok": False, "error": str(e)}, status=400)

    correct = item.question.answers.get(is_correct=True)
    data = {
        "ok": True,
        "is_correct": item.is_correct,
        "selected_answer_id": item.selected_answer_id,
        "correct_answer_id": correct.pk,
        "explanation": item.question.explanation,
    }
    if exam.is_exam:
        data["time_left"] = exam.time_left_seconds
    return JsonResponse(data)


@login_required
@require_POST
def exam_finish(request, pk):
    exam = get_object_or_404(Exam, pk=pk, user=request.user)
    exam = services.finish_exam(exam)
    return redirect("result", pk=exam.pk)


@login_required
def exam_start(request):
    if request.method == "POST":
        try:
            exam = services.start_exam(request.user)
        except services.ExamError as e:
            messages.warning(request, str(e))
            return redirect("exam_start")
        if exam.resumed:
            messages.info(request, "Sizda tugallanmagan imtihon bor — davom ettiryapsiz.")
        elif exam.total_questions < settings.EXAM_QUESTION_COUNT:
            messages.warning(
                request,
                f"Bazada savollar yetarli emas: imtihonda {exam.total_questions} ta savol boʻladi.",
            )
        return redirect("exam", pk=exam.pk)

    current = (
        Exam.objects.filter(user=request.user, mode=Exam.MODE_EXAM, status=Exam.STATUS_IN_PROGRESS)
        .order_by("-started_at")
        .first()
    )
    if current is not None and services.expire_if_needed(current):
        current = None
    return render(request, "quiz/exam_start.html", {
        "current": current,
        "question_count": settings.EXAM_QUESTION_COUNT,
        "minutes": settings.EXAM_DURATION_SECONDS // 60,
        "max_mistakes": settings.EXAM_MAX_MISTAKES,
        "min_correct": settings.EXAM_QUESTION_COUNT - settings.EXAM_MAX_MISTAKES,
        "available": Question.objects.filter(is_active=True).count(),
    })


@login_required
def exam(request, pk):
    exam = get_object_or_404(Exam, pk=pk, user=request.user, mode=Exam.MODE_EXAM)
    if services.expire_if_needed(exam):
        messages.warning(request, "Imtihon vaqti tugadi. Natijangiz quyida.")
        return redirect("result", pk=exam.pk)
    if not exam.is_in_progress:
        return redirect("result", pk=exam.pk)
    items = _session_items(exam)
    return render(request, "quiz/exam.html", {
        "exam": exam,
        "items": items,
        "time_left": exam.time_left_seconds,
        "report_reasons": QuestionReport.REASON_CHOICES,
        "start_index": next((n for n, i in enumerate(items) if not i.selected_answer_id), 0),
    })
