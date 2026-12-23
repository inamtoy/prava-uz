"""Savollarni mavzularga biriktiradi: savollar/mavzular.json.

Savol ID bo'yicha emas, matni va rasmi izi (`theme_key`) bo'yicha topiladi. Mavzusi bor savolga tegilmaydi
(admin'dagi o'zgarish saqlanadi); `--force` — hammasini fayldagidek qiladi.
"""

import json
from collections import Counter

from django.conf import settings
from django.core.management.base import BaseCommand
from django.db import transaction

from quiz.models import Question, Theme
from quiz.utils import theme_key

DATA_FILE = settings.BASE_DIR / "savollar" / "mavzular.json"


class Command(BaseCommand):
    help = "Savollarni mavzularga biriktiradi (savollar/mavzular.json)."

    def add_arguments(self, parser):
        parser.add_argument("--force", action="store_true", help="Mavzusi bor savollarni ham qayta biriktirish")

    @transaction.atomic
    def handle(self, *args, force=False, **options):
        data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
        by_key = {}
        for order, row in enumerate(data["themes"], start=1):
            theme, _ = Theme.objects.get_or_create(slug=row["slug"], defaults={"name": row["name"], "order": order})
            by_key.update(dict.fromkeys(row["questions"], theme))
        changed = []
        for q in Question.objects.only("id", "text", "image", "theme"):
            theme = by_key.get(theme_key(q.text, q.image))
            if theme and q.theme_id != theme.pk and (force or q.theme_id is None):
                q.theme = theme
                changed.append(q)
        Question.objects.bulk_update(changed, ["theme"], batch_size=500)
        counts = Counter(Question.objects.filter(is_active=True).values_list("theme__name", flat=True))
        missing = counts.pop(None, 0)
        self.stdout.write(f"Biriktirildi: {len(changed)} ta savol, {len(counts)} ta mavzu.")
        if missing:
            self.stdout.write(self.style.WARNING(f"Mavzusiz faol savollar: {missing} ta (admin'da belgilang)."))
