"""Imtihon va mashq mantiqi. View'lar faqat shu funksiyalarni chaqiradi."""

import random
from datetime import timedelta

from django.conf import settings
from django.db import transaction
from django.db.models import Count, Max, Q
from django.db.models.functions import TruncDate
from django.http import Http404
from django.utils import timezone

from quiz.models import Answer, Question, SavedQuestion, Theme, Topic
from quiz.utils import question_key

from .models import Exam, ExamAnswer

FINISHED_STATUSES = (Exam.STATUS_FINISHED, Exam.STATUS_EXPIRED)


class ExamError(Exception):
    """Foydalanuvchiga ko'rsatiladigan xato (matni o'zbekcha)."""


class ExamExpired(ExamError):
    pass


def _create_session(user, mode, questions, topic=None, theme=None):
    if not questions:
        raise ExamError("Hozircha savollar mavjud emas.")
    exam = Exam.objects.create(
        user=user,
        mode=mode,
        topic=topic,
        theme=theme,
        total_questions=len(questions),
        duration_seconds=settings.EXAM_DURATION_SECONDS,
    )
    ExamAnswer.objects.bulk_create([
        ExamAnswer(exam=exam, question=q, order=i) for i, q in enumerate(questions, start=1)
    ])
    return exam


def _pick_exam_questions(count):
    """Tasodifiy `count` ta faol savol; matni va rasmi bir xil savollardan faqat bittasi olinadi.

    Bir xil savol bir necha biletda takrorlanadi (rasmiy biletlarda ham shunday) — ular bazada qoladi,
    lekin bitta imtihonda ikki marta chiqmasligi kerak.
    """
    picked, seen = [], set()
    for q in Question.objects.filter(is_active=True).order_by("?").iterator(chunk_size=100):
        key = question_key(q.text, q.image)
        if key in seen:
            continue
        seen.add(key)
        picked.append(q)
        if len(picked) == count:
            break
    return picked


@transaction.atomic
def start_exam(user):
    """Ochiq imtihon bo'lsa — uni qaytaradi (exam.resumed=True), aks holda yangisini yaratadi."""
    current = (
        Exam.objects.filter(user=user, mode=Exam.MODE_EXAM, status=Exam.STATUS_IN_PROGRESS)
        .order_by("-started_at")
        .first()
    )
    if current is not None:
        if not expire_if_needed(current):
            current.resumed = True
            return current

    exam = _create_session(user, Exam.MODE_EXAM, _pick_exam_questions(settings.EXAM_QUESTION_COUNT))
    exam.resumed = False
    return exam


@transaction.atomic
def start_practice(user, topic):
    questions = list(
        topic.questions.filter(is_active=True).order_by("?")[: settings.PRACTICE_QUESTION_COUNT]
    )
    if not questions:
        raise ExamError("Bu biletda hozircha savollar yoʻq.")
    return _create_session(user, Exam.MODE_PRACTICE, questions, topic=topic)


def mistake_question_ids(user):
    """"Xatolarim": foydalanuvchi xato javob bergan va keyin ketma-ket MISTAKES_CLEAR_STREAK marta
    to'g'ri yechmagan faol savollar — eng oxirgi xato birinchi.

    Barcha rejimlar hisobga olinadi (imtihon ham). Javob berilmagan savol bu yerda xato emas.
    """
    rows = (
        ExamAnswer.objects.filter(exam__user=user, answered_at__isnull=False, question__is_active=True)
        .order_by("answered_at", "id")
        .values_list("question_id", "is_correct", "answered_at")
    )
    need = settings.MISTAKES_CLEAR_STREAK
    state = {}  # question_id -> [ketma-ket to'g'ri, oxirgi xato vaqti]
    for qid, ok, at in rows:
        if not ok:
            state[qid] = [0, at]
        elif qid in state:
            state[qid][0] += 1
            if state[qid][0] >= need:
                del state[qid]
    return [qid for qid, _ in sorted(state.items(), key=lambda kv: kv[1][1], reverse=True)]


@transaction.atomic
def start_mistakes(user):
    """Xato qilingan savollardan mashq (eng oxirgi xatolardan, ko'pi bilan PRACTICE_QUESTION_COUNT ta)."""
    ids = mistake_question_ids(user)
    if not ids:
        raise ExamError("Hozircha xatolaringiz yoʻq — biletlar boʻyicha mashq qiling.")
    return _create_session(user, Exam.MODE_MISTAKES, _pick_unique(ids))


@transaction.atomic
def start_saved(user):
    """Saqlangan savollardan mashq (eng oxirgi saqlanganlardan, ko'pi bilan PRACTICE_QUESTION_COUNT ta)."""
    ids = list(
        SavedQuestion.objects.filter(user=user, question__is_active=True).values_list("question_id", flat=True)
    )
    if not ids:
        raise ExamError("Saqlangan savollar yoʻq. Savol yonidagi belgini bosib saqlang.")
    return _create_session(user, Exam.MODE_SAVED, _pick_unique(ids))


@transaction.atomic
def start_theme(user, theme):
    """Mavzu bo'yicha mashq: avval hali to'g'ri yechilmagan savollar, yetmasa — yechilganlaridan ham."""
    ids = list(theme.questions.filter(is_active=True).values_list("id", flat=True))
    if not ids:
        raise ExamError("Bu mavzuda hozircha savollar yoʻq.")
    solved = set(_solved_answers(user).filter(question__theme=theme).values_list("question_id", flat=True))
    random.shuffle(ids)
    ids.sort(key=lambda i: i in solved)
    return _create_session(user, Exam.MODE_THEME, _pick_unique(ids), theme=theme)


def theme_progress(user):
    """Savoli bor mavzular ro'yxati: `question_count`, `solved` (mashqda kamida bir marta to'g'ri yechilgan) va `progress` (%)."""
    solved = {
        r["question__theme_id"]: r["n"]
        for r in _solved_answers(user).filter(question__theme__isnull=False)
        .values("question__theme_id").annotate(n=Count("question_id", distinct=True))
    }
    themes = list(
        Theme.objects.annotate(question_count=Count("questions", filter=Q(questions__is_active=True)))
        .filter(question_count__gt=0).order_by("order", "name")
    )
    for t in themes:
        t.solved = solved.get(t.pk, 0)
        t.progress = round(t.solved * 100 / t.question_count)
    return themes


def _solved_answers(user):
    """Mashqda to'g'ri yechilgan faol savollar javoblari (bilet, mavzu va umumiy progress uchun bitta qoida)."""
    return ExamAnswer.objects.filter(
        exam__user=user, exam__mode__in=Exam.PRACTICE_MODES, is_correct=True, question__is_active=True
    )


def _pick_unique(ids):
    """Berilgan tartibdagi birinchi PRACTICE_QUESTION_COUNT ta savol (bir xillaridan bittasi), aralashtirilgan."""
    by_id = Question.objects.in_bulk(ids)
    picked, seen = [], set()
    for qid in ids:
        q = by_id[qid]
        key = question_key(q.text, q.image)
        if key in seen:
            continue
        seen.add(key)
        picked.append(q)
        if len(picked) == settings.PRACTICE_QUESTION_COUNT:
            break
    random.shuffle(picked)
    return picked


WEEKDAYS_UZ = ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"]
STREAK_LOOKBACK_DAYS = 400


def daily_progress(user, today=None):
    """Kunlik maqsad va seriya. Kun — Toshkent vaqti bo'yicha; hisob — javob berilgan savollar soni.

    Seriya: maqsad bajarilgan ketma-ket kunlar. Bugun hali bajarilmagan bo'lsa seriya kechagidan
    hisoblanadi (kun oxirigacha uzilmaydi).
    """
    today = today or timezone.localdate()
    rows = (
        ExamAnswer.objects.filter(
            exam__user=user,
            answered_at__isnull=False,
            answered_at__date__gte=today - timedelta(days=STREAK_LOOKBACK_DAYS),
        )
        .annotate(day=TruncDate("answered_at"))
        .values("day")
        .annotate(n=Count("id"))
    )
    counts = {r["day"]: r["n"] for r in rows}
    goal = user.daily_goal or 20

    def reached(day):
        return counts.get(day, 0) >= goal

    streak = 0
    day = today if reached(today) else today - timedelta(days=1)
    while reached(day):
        streak += 1
        day -= timedelta(days=1)

    done = counts.get(today, 0)
    monday = today - timedelta(days=today.weekday())
    calendar_week = []
    for i in range(7):
        d = monday + timedelta(days=i)
        calendar_week.append({
            "date": d,
            "label": WEEKDAYS_UZ[i],
            "count": counts.get(d, 0),
            "reached": reached(d),
            "is_today": d == today,
            "is_future": d > today,
        })
    week = []
    for i in range(6, -1, -1):
        d = today - timedelta(days=i)
        week.append({
            "date": d,
            "label": WEEKDAYS_UZ[d.weekday()],
            "count": counts.get(d, 0),
            "reached": reached(d),
            "is_today": i == 0,
        })
    return {
        "goal": goal,
        "today": done,
        "percent": min(100, round(done * 100 / goal)),
        "reached": done >= goal,
        "left": max(0, goal - done),
        "streak": streak,
        "week": week,  # oxirgi 7 kun (eski ilova versiyalari uchun)
        "calendar_week": calendar_week,  # joriy hafta, dushanbadan yakshanbagacha
    }


def ticket_progress(user, topics=None):
    """Biletlar bo'yicha holat: {"next": keyingi yechilmagan bilet yoki None, "solved": n, "total": n}.

    `next` — tartib bo'yicha birinchi yechilmagan bilet (bosh ekrandagi asosiy tugma uchun).

    Bilet yechilgan: shu bilet bo'yicha mashq yakunlangan yoki undagi hamma savolga javob berilgan;
    yoki biletdagi hamma faol savol turli bilet mashqlarida o'tilgan (biletlar qayta bo'lingandan keyin ham saqlanadi).
    Bilet bo'yicha boshlangan (kamida 1 javobli) ochiq mashq bo'lsa — `session` (davom ettirish uchun).
    Hamma bilet yechilgan bo'lsa `next` = None.
    `topics` — tartiblangan, `question_count` li biletlar (oldindan yuklangan bo'lsa, qayta so'ralmaydi).
    """
    if topics is None:
        topics = Topic.objects.annotate(
            question_count=Count("questions", filter=Q(questions__is_active=True))
        ).order_by("order", "name")
    topics = [t for t in topics if t.question_count]
    sessions = (
        Exam.objects.filter(user=user, mode=Exam.MODE_PRACTICE)
        .annotate(answered=Count("items", filter=Q(items__selected_answer__isnull=False)))
        .values("id", "topic_id", "status", "total_questions", "answered")
        .order_by("-started_at")
    )
    solved, open_session, regrouped = set(), {}, False
    for e in sessions:
        if e["topic_id"] is None:  # biletlar qayta bo'lingunga qadar yechilgan mashq (regroup_tickets)
            regrouped = True
            continue
        if e["status"] != Exam.STATUS_IN_PROGRESS or (e["total_questions"] and e["answered"] >= e["total_questions"]):
            solved.add(e["topic_id"])
        elif e["answered"] > 0:
            open_session.setdefault(e["topic_id"], e)  # eng oxirgisi
    if regrouped:
        covered = dict(
            ExamAnswer.objects.filter(exam__user=user, exam__mode=Exam.MODE_PRACTICE, question__is_active=True)
            .filter(Q(exam__status__in=FINISHED_STATUSES) | Q(selected_answer__isnull=False))
            .values_list("question__topic_id")
            .annotate(n=Count("question_id", distinct=True))
        )
        solved.update(t.pk for t in topics if covered.get(t.pk, 0) >= t.question_count)
    solved_count = sum(1 for t in topics if t.pk in solved)
    for topic in topics:
        if topic.pk in solved:
            continue
        e = open_session.get(topic.pk)
        return {"solved": solved_count, "total": len(topics), "next": {
            "slug": topic.slug,
            "name": topic.name,
            "number": topic.order,
            "question_count": topic.question_count,
            "session": (
                {"id": e["id"], "answered_count": e["answered"], "total_questions": e["total_questions"]} if e else None
            ),
        }}
    return {"solved": solved_count, "total": len(topics), "next": None}


def current_session(user):
    """Eng oxirgi tugallanmagan sessiya (imtihon yoki mashq) — "Davom ettirish" uchun. Muddati o'tgan imtihon yopiladi."""
    sessions = (
        Exam.objects.filter(user=user, status=Exam.STATUS_IN_PROGRESS)
        .select_related("topic", "theme")
        .annotate(answered=Count("items", filter=Q(items__selected_answer__isnull=False)))
        .order_by("-started_at", "-id")[:5]  # bir lahzada boshlangan bo'lsa — keyingisi
    )
    for exam in sessions:
        if expire_if_needed(exam):
            continue
        answered = exam.answered
        # Bitta ham javob berilmagan mashq — tasodifan ochilgan; davom ettirishga taklif qilinmaydi
        if not exam.is_exam and answered == 0:
            continue
        exam.answered_count = answered
        exam.minutes_left = (exam.time_left_seconds or 0) // 60
        return exam
    return None


LEADERBOARD_SIZE = 10


def week_start(today=None):
    """Joriy haftaning dushanbasi (Toshkent vaqti)."""
    today = today or timezone.localdate()
    return today - timedelta(days=today.weekday())


def weekly_leaderboard(user, today=None, size=LEADERBOARD_SIZE):
    """Haftalik reyting: dushanbadan beri to'g'ri javoblar soni (barcha rejimlar).

    Reytingga faqat faol, admin bo'lmagan va "reytingda ko'rinish"ni o'chirmagan foydalanuvchilar kiradi.
    Teng natijada — shu hafta birinchi bo'lib shu songa erishgan (oxirgi to'g'ri javobi oldinroq) yuqorida.
    """
    from accounts.models import User

    start = week_start(today)
    rows = list(
        ExamAnswer.objects.filter(
            is_correct=True,
            answered_at__date__gte=start,
            exam__user__is_active=True,
            exam__user__show_in_leaderboard=True,
        )
        .exclude(exam__user__role=User.ROLE_ADMIN)
        .values("exam__user_id", "exam__user__first_name", "exam__user__username")
        .annotate(correct=Count("id"), last=Max("answered_at"))
        .order_by("-correct", "last", "exam__user_id")
    )
    ranked = [
        {
            "rank": n,
            "user_id": r["exam__user_id"],
            "name": r["exam__user__first_name"] or r["exam__user__username"],
            "correct": r["correct"],
            "is_me": r["exam__user_id"] == user.pk,
        }
        for n, r in enumerate(rows, start=1)
    ]
    me = next((r for r in ranked if r["is_me"]), None)
    my_correct = (
        me["correct"]
        if me
        else ExamAnswer.objects.filter(exam__user=user, is_correct=True, answered_at__date__gte=start).count()
    )
    return {
        "week_start": start,
        "week_end": start + timedelta(days=6),
        "top": ranked[:size],
        "me": me,  # None — reytingda yo'q (yashirgan, admin yoki shu hafta to'g'ri javob yo'q)
        "my_correct": my_correct,
        "hidden": not user.show_in_leaderboard,
        "participants": len(ranked),
        # TOP-10 dan tashqarida bo'lsa: 10-o'rinni ortda qoldirish uchun kerakli to'g'ri javoblar
        "to_top": (ranked[size - 1]["correct"] - me["correct"] + 1) if me and me["rank"] > size else 0,
    }


def overall_progress(user, total=None):
    """Mashqda kamida bir marta to'g'ri yechilgan faol savollar ulushi. `total` — faol savollar soni (ma'lum bo'lsa)."""
    if total is None:
        total = Question.objects.filter(is_active=True).count()
    solved = _solved_answers(user).values("question_id").distinct().count()
    return {"total": total, "solved": solved, "percent": round(solved * 100 / total) if total else 0}


def expire_if_needed(exam):
    """Muddat o'tgan ochiq imtihonni yakunlaydi. Yakunlangan bo'lsa True qaytaradi."""
    if exam.is_in_progress and exam.is_expired:
        finish_exam(exam)
        return True
    return False


def save_answer(exam, question_id, answer_id, user=None):
    if user is not None and exam.user_id != user.pk:
        raise Http404
    if not exam.is_in_progress:
        raise ExamError("Bu imtihon allaqachon yakunlangan.")
    # Muddat tekshiruvi transaksiyadan tashqarida: xato ko'tarilganda ham imtihon yopilib qoladi.
    if expire_if_needed(exam):
        raise ExamExpired("Imtihon vaqti tugadi. Javob qabul qilinmadi.")

    with transaction.atomic():
        try:
            item = ExamAnswer.objects.select_for_update().get(exam=exam, question_id=question_id)
        except (ExamAnswer.DoesNotExist, ValueError, TypeError):
            raise ExamError("Bu savol ushbu imtihonga tegishli emas.")
        try:
            answer = Answer.objects.get(pk=answer_id, question_id=item.question_id)
        except (Answer.DoesNotExist, ValueError, TypeError):
            raise ExamError("Bu javob ushbu savolga tegishli emas.")

        # Birinchi javob hisoblanadi — to'g'ri/xato darrov ko'rsatiladi, keyin o'zgartirib bo'lmaydi.
        if item.selected_answer_id is not None:
            return item

        item.selected_answer = answer
        item.is_correct = answer.is_correct  # faqat serverdagi qiymat
        item.answered_at = timezone.now()
        item.save(update_fields=["selected_answer", "is_correct", "answered_at"])
        return item


@transaction.atomic
def finish_exam(exam):
    exam = Exam.objects.select_for_update().get(pk=exam.pk)
    if not exam.is_in_progress:
        return exam
    now = timezone.now()
    exam.score = exam.items.filter(is_correct=True).count()
    if exam.is_exam:
        # Javob berilmagan savol is_correct=False — ya'ni xato hisoblanadi.
        exam.is_passed = exam.mistakes <= settings.EXAM_MAX_MISTAKES
        exam.status = Exam.STATUS_EXPIRED if now > exam.deadline else Exam.STATUS_FINISHED
        exam.finished_at = min(now, exam.deadline)
    else:
        exam.is_passed = None
        exam.status = Exam.STATUS_FINISHED
        exam.finished_at = now
    exam.save(update_fields=["score", "is_passed", "status", "finished_at"])
    return exam


def user_stats(user):
    finished = Exam.objects.filter(user=user, status__in=FINISHED_STATUSES)
    exams = list(finished.filter(mode=Exam.MODE_EXAM).only("score", "total_questions", "is_passed"))
    percents = [e.percent for e in exams]

    # Biletlar bo'yicha faqat mashq: imtihon savollari barcha biletlardan tasodifiy (har biletga 0–2 ta),
    # ular hisobga olinsa ochilmagan biletlarda ham foiz chiqib qoladi
    rows = (
        ExamAnswer.objects.filter(exam__in=finished, exam__mode__in=Exam.PRACTICE_MODES, selected_answer__isnull=False)
        .values("question__topic_id")
        .annotate(total=Count("id"), correct=Count("id", filter=Q(is_correct=True)))
    )
    by_topic = {r["question__topic_id"]: r for r in rows}
    topics = []
    for topic in Topic.objects.all():
        r = by_topic.get(topic.pk)
        total = r["total"] if r else 0
        correct = r["correct"] if r else 0
        topics.append({
            "topic": topic,
            "total": total,
            "correct": correct,
            "percent": round(correct * 100 / total) if total else 0,
        })
    attempted = [t for t in topics if t["total"]]
    weakest = sorted(attempted, key=lambda t: (t["percent"], -t["total"]))[:3]

    return {
        "total_exams": len(exams),
        "passed_exams": sum(1 for e in exams if e.is_passed),
        "average_percent": round(sum(percents) / len(percents)) if percents else 0,
        "best_percent": max(percents) if percents else 0,
        "practice_count": finished.filter(mode__in=Exam.PRACTICE_MODES).count(),
        "topics": topics,
        "practiced_topics": attempted,
        "weakest_topics": weakest,
    }


def answer_summary(user, topics):
    """Bosh sahifa ko'rsatkichlari: barcha javoblar (imtihon ham) soni va aniqligi, eng kuchsiz 3 bilet.

    Kuchsiz biletlar qoidasi `user_stats` dagidek: faqat yakunlangan mashqlar.
    """
    in_practice = Q(exam__mode__in=Exam.PRACTICE_MODES, exam__status__in=FINISHED_STATUSES)
    rows = {
        r["question__topic_id"]: r
        for r in ExamAnswer.objects.filter(exam__user=user, selected_answer__isnull=False)
        .values("question__topic_id")
        .annotate(
            total=Count("id"),
            correct=Count("id", filter=Q(is_correct=True)),
            practice_total=Count("id", filter=in_practice),
            practice_correct=Count("id", filter=in_practice & Q(is_correct=True)),
        )
    }
    total = sum(r["total"] for r in rows.values())
    correct = sum(r["correct"] for r in rows.values())
    practiced = [
        {
            "topic": t,
            "total": rows[t.pk]["practice_total"],
            "percent": round(rows[t.pk]["practice_correct"] * 100 / rows[t.pk]["practice_total"]),
        }
        for t in topics if t.pk in rows and rows[t.pk]["practice_total"]
    ]
    return {
        "total": total,
        "correct": correct,
        "wrong": total - correct,
        "percent": round(correct * 100 / total) if total else 0,
        "weakest": sorted(practiced, key=lambda t: (t["percent"], -t["total"]))[:3],
    }


def recent_results(user, size=4):
    """Oxirgi yakunlangan imtihon va mashqlar."""
    return list(
        Exam.objects.filter(user=user, status__in=FINISHED_STATUSES)
        .select_related("topic", "theme")
        .order_by("-finished_at", "-id")[:size]
    )


def topic_progress(user, topics=None):
    """{topic_id: %} — biletdagi faol savollardan mashqda kamida bir marta to'g'ri yechilganlari ulushi.

    `topics` — `question_count` li biletlar (oldindan yuklangan bo'lsa, qayta so'ralmaydi).
    """
    solved = (
        _solved_answers(user)
        .values("question__topic_id")
        .annotate(n=Count("question_id", distinct=True))
    )
    solved = {r["question__topic_id"]: r["n"] for r in solved}
    if topics is None:
        topics = Topic.objects.annotate(question_count=Count("questions", filter=Q(questions__is_active=True)))
    return {
        t.pk: round(solved.get(t.pk, 0) * 100 / t.question_count) if t.question_count else 0 for t in topics
    }
