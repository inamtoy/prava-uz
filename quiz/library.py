"""Savollar kutubxonasi: qidiruv, saqlangan savollar, xato haqida xabar (sayt va API uchun bitta mantiq)."""

from django.db import transaction

from results.models import Exam
from results.services import ExamError, expire_if_needed

from .models import Answer, Question, QuestionReport, SavedQuestion
from .utils import search_text

SEARCH_MIN_LENGTH = 2
SEARCH_LIMIT = 50


def has_open_exam(user):
    """Imtihon ketayotganda qidiruv va saqlanganlarda to'g'ri javob ko'rsatilmaydi."""
    exams = Exam.objects.filter(user=user, mode=Exam.MODE_EXAM, status=Exam.STATUS_IN_PROGRESS)
    return any(not expire_if_needed(e) for e in exams)


def saved_ids(user):
    return set(SavedQuestion.objects.filter(user=user).values_list("question_id", flat=True))


def _load(ids, saved):
    """Berilgan tartibda savollar (bileti va javoblari bilan), `is_saved` belgisi qo'yilgan."""
    by_id = {q.pk: q for q in Question.objects.filter(pk__in=ids).select_related("topic").prefetch_related("answers")}
    questions = [by_id[i] for i in ids if i in by_id]
    for q in questions:
        q.is_saved = q.pk in saved
    return questions


def saved_questions(user):
    ids = list(SavedQuestion.objects.filter(user=user, question__is_active=True).values_list("question_id", flat=True))
    return _load(ids, set(ids))


def set_saved(user, question, saved):
    if saved:
        SavedQuestion.objects.get_or_create(user=user, question=question)
    else:
        SavedQuestion.objects.filter(user=user, question=question).delete()


def search(user, query):
    """Faol savollar: hamma so'z savol yoki javob matnida uchrashi kerak; raqam savol ID'si ham bo'lishi mumkin.

    Tutuq belgilari turlicha yozilgani uchun solishtirish Python'da (1400 ga yaqin savol — bir necha o'n ms).
    Qaytaradi: (savollar, jami topilgan). Savol matnida topilganlar birinchi.
    """
    raw = (query or "").strip().lstrip("#")
    words = search_text(raw).split()
    if not words or (len("".join(words)) < SEARCH_MIN_LENGTH and not raw.isdecimal()):
        return [], 0
    answers = {}
    for qid, text in Answer.objects.filter(question__is_active=True).values_list("question_id", "text"):
        answers.setdefault(qid, []).append(text)
    by_id, in_text, in_answers = [], [], []
    for qid, text in Question.objects.filter(is_active=True).values_list("id", "text"):
        body = search_text(text)
        if raw == str(qid):
            by_id.append(qid)
        elif all(w in body for w in words):
            in_text.append(qid)
        else:
            full = body + " " + search_text(" ".join(answers.get(qid, [])))
            if all(w in full for w in words):
                in_answers.append(qid)
    ids = by_id + in_text + in_answers
    return _load(ids[:SEARCH_LIMIT], saved_ids(user)), len(ids)


@transaction.atomic
def report(user, question, reason, comment=""):
    if reason not in dict(QuestionReport.REASON_CHOICES):
        raise ExamError("Xabar sababini tanlang.")
    comment = str(comment or "").strip()[: QuestionReport.COMMENT_MAX]
    if reason == "other" and not comment:
        raise ExamError("Nima xato ekanini qisqacha yozing.")
    obj, _ = QuestionReport.objects.update_or_create(
        user=user, question=question, is_resolved=False, defaults={"reason": reason, "comment": comment}
    )
    return obj
