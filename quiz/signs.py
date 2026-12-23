"""Yo'l belgilari ma'lumotnomasi (sayt va API uchun bitta manba).

Ma'lumot kam o'zgaradi va foydalanuvchiga bog'liq emas, shuning uchun bazada emas, faylda:
`savollar/belgilar.json`, rasmlar — `static/img/signs/`. Ikkalasini `tools/build_signs.py` yasaydi.
"""

import json
from functools import lru_cache

from django.conf import settings
from django.templatetags.static import static

from .utils import search_text

DATA_FILE = settings.BASE_DIR / "savollar" / "belgilar.json"
PRACTICE_THEME = "belgilar"  # "Yoʻl belgilari" mavzusi (quiz.Theme.slug)


@lru_cache(maxsize=1)
def load():
    """{"groups": [{slug, name, summary, signs: [{code, name, text, images: [{code, url}], search}]}], "credits": [...]}"""
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    for group in data["groups"]:
        for sign in group["signs"]:
            codes = [i["code"] for i in sign["images"]]
            sign["search"] = search_text(" ".join([sign["code"], *codes, sign["name"], sign["text"]]))
            for image in sign["images"]:
                image["url"] = static(f"img/signs/{image['file']}")
    return data


def groups():
    return load()["groups"]


def credits():
    """Rasmlar mualliflari: Wikimedia fayllari (litsenziya talabi) va o'zimiz chizganlar."""
    return load()["credits"]


def sign_count():
    return sum(len(g["signs"]) for g in groups())
