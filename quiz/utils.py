"""Savollar bilan ishlash uchun umumiy yordamchilar."""

import hashlib
import random
import re


def normalize_text(s):
    """Bo'sh joylar bitta probelga keltiriladi, kichik harfga o'tkaziladi."""
    return " ".join((s or "").split()).lower()


def question_key(text, image):
    """Bir xil savolni aniqlash kaliti: normallashtirilgan matn + rasm fayli yo'li.

    Rasmli savolda `image` — ImageFieldFile yoki yo'l satri; rasmsizda bo'sh.
    """
    name = getattr(image, "name", image) or ""
    return normalize_text(text), name


def theme_key(text, image):
    """savollar/mavzular.json dagi savol izi: matn (ortiqcha bo'sh joylarsiz) va rasm yo'li."""
    name = getattr(image, "name", image) or ""
    return hashlib.sha1(f"{' '.join(text.split())}|{name}".encode()).hexdigest()[:10]


# Boshqa variantlarga o'rni bilan ishora qiladigan javoblar: "1 va 2.", "C va B javoblar toʻgʻri",
# "Yuqoridagi barcha holatlar", "Sanab oʻtilgan hamma ...". Bunday savolda tartib o'zgarmasligi shart.
_POSITIONAL = re.compile(
    r"sanab|yuqorida|quyida|javob|variant|barcha|hamma"
    r"|^\W*\d\s*(?:,\s*\d\s*)*(?:va|yoki|,)\s*\d\W*$"
    r"|^\W*[a-e]\s+va\s+[a-e]\b",
    re.IGNORECASE,
)


def has_positional_answers(answers):
    return any(_POSITIONAL.search(a.text) for a in answers)


def shuffled_answers(answers, seed):
    """Javoblar aralashtirilgan tartibda. `seed` bir xil bo'lsa tartib ham bir xil (sahifa yangilansa o'zgarmaydi)."""
    answers = list(answers)
    if not has_positional_answers(answers):
        random.Random(seed).shuffle(answers)
    return answers


_APOSTROPHES = re.compile("[ʻʼ‘’'`´]")


def search_text(s):
    """Qidiruv uchun: kichik harf, bitta bo'sh joy, tutuq belgilarisiz ("to'g'ri", "toʻgʻri" va "togri" bir xil)."""
    return _APOSTROPHES.sub("", normalize_text(s))


def split_tickets(items, size, is_active):
    """Berilgan tartibda biletlarga bo'lish: har biletda `size` ta faol savol (oxirgisida qolgani).

    Nofaol savollar o'z o'rnidagi biletga qo'shiladi, lekin hisobga kirmaydi.
    """
    ticket, active = [], 0
    for item in items:
        ticket.append(item)
        active += bool(is_active(item))
        if active == size:
            yield ticket
            ticket, active = [], 0
    if ticket:
        yield ticket
