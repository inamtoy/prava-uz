"""Mobil ilova uchun JSON ko'rinishlar. To'g'ri javob faqat savolga javob berilgandan keyin qaytariladi."""

from django.utils import timezone

from quiz import library


def image_url(request, question):
    if not question.image:
        return None
    return request.build_absolute_uri(question.image.url)


def user_data(user):
    return {
        "id": user.pk,
        "username": user.username,
        "first_name": user.first_name,
        "email": user.email,
        "daily_goal": user.daily_goal,
        "daily_goal_choices": [v for v, _ in user.DAILY_GOAL_CHOICES],
        "show_in_leaderboard": user.show_in_leaderboard,
        **exam_date_data(user),
    }


def exam_date_data(user):
    return {
        "exam_date": user.exam_date.isoformat() if user.exam_date else None,
        "exam_days_left": user.exam_days_left,
    }


def daily_data(d):
    def days(rows):
        return [{**w, "date": w["date"].isoformat()} for w in rows]

    return {**d, "week": days(d["week"]), "calendar_week": days(d["calendar_week"])}


def current_data(exam):
    data = exam_summary(exam)
    data.update({
        "answered_count": exam.answered_count,
        "time_left": exam.time_left_seconds if exam.is_exam else None,
    })
    return data


def topic_data(topic, progress=0):
    return {
        "id": topic.pk,
        "slug": topic.slug,
        "name": topic.name,
        "order": topic.order,
        "question_count": getattr(topic, "question_count", None),
        "progress": progress,
    }


def theme_data(theme):
    return {
        "slug": theme.slug,
        "name": theme.name,
        "question_count": theme.question_count,
        "solved": theme.solved,
        "progress": theme.progress,
    }


def answer_feedback(item, correct_answer):
    """Javob berilgan savol uchun natija: saytdagi /api/imtihon/<id>/javob/ bilan bir xil maydonlar."""
    return {
        "is_correct": item.is_correct,
        "selected_answer_id": item.selected_answer_id,
        "correct_answer_id": correct_answer.pk if correct_answer else None,
        "explanation": item.question.explanation,
    }


def item_data(request, item, saved=frozenset()):
    q = item.question
    answers = item.display_answers
    data = {
        "question_id": q.pk,
        "order": item.order,
        "text": q.text,
        "image": image_url(request, q),
        "answers": [{"id": a.pk, "text": a.text} for a in answers],
        "answered": item.selected_answer_id is not None,
        "is_saved": q.pk in saved,
    }
    if item.selected_answer_id is not None:
        data.update(answer_feedback(item, next((a for a in answers if a.is_correct), None)))
    return data


def exam_summary(exam):
    return {
        "id": exam.pk,
        "mode": exam.mode,
        "status": exam.status,
        "topic": exam.subject_name or None,  # bilet yoki mavzu nomi
        "started_at": timezone.localtime(exam.started_at).isoformat(),
        "total_questions": exam.total_questions,
        "score": exam.score,
        "percent": exam.percent,
        "is_passed": exam.is_passed,
    }


def session_data(request, exam, items):
    data = exam_summary(exam)
    saved = library.saved_ids(exam.user)
    data.update({
        "time_left": exam.time_left_seconds if exam.is_exam else None,
        "duration_seconds": exam.duration_seconds if exam.is_exam else None,
        "items": [item_data(request, i, saved) for i in items],
    })
    return data


def result_data(request, exam, items):
    data = exam_summary(exam)
    mistakes = []
    for item in items:
        if item.is_correct:
            continue
        answers = list(item.question.answers.all())
        correct = next((a for a in answers if a.is_correct), None)
        mistakes.append({
            "question_id": item.question_id,
            "order": item.order,
            "text": item.question.text,
            "image": image_url(request, item.question),
            "selected_answer": item.selected_answer.text if item.selected_answer_id else None,
            "correct_answer": correct.text if correct else None,
            "explanation": item.question.explanation,
        })
    data.update({
        "mistakes_count": exam.mistakes,
        "answered_count": sum(1 for i in items if i.selected_answer_id),
        "elapsed_seconds": exam.elapsed_seconds,
        "mistakes": mistakes,
    })
    return data


def question_data(request, q, hide_answers=False):
    """Qidiruv va saqlanganlar uchun savol. Imtihon ketayotganda (`hide_answers`) to'g'ri javob qaytarilmaydi."""
    data = {
        "question_id": q.pk,
        "topic": q.topic.name,
        "text": q.text,
        "image": image_url(request, q),
        "is_saved": q.is_saved,
        "answers": [{"id": a.pk, "text": a.text} for a in q.answers.all()],
    }
    if not hide_answers:
        data["correct_answer_id"] = next((a.pk for a in q.answers.all() if a.is_correct), None)
        data["explanation"] = q.explanation
    return data
