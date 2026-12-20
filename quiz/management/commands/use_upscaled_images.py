"""Savol rasmlarini Upscayl bilan tiniqlashtirilgan nusxaga almashtirish (yoki qaytarish).

Nusxalar tashqarida tayyorlanadi (Upscayl Standard 4x -> 2x JPEG) va --dir papkasida
<nom>_2x.jpg ko'rinishida turadi, bu yerda <nom> = media/questions/<nom>_asl.jpeg.
--apply: nusxa media/questions/<nom>_2x.jpg ga ko'chiriladi va savol shu faylga ulanadi.
Asl fayl o'chirilmaydi. --revert: _2x ga ulangan savollar yana _asl ga qaytariladi.
Sukut bo'yicha faqat hisobot, hech narsa o'zgarmaydi.

    python manage.py use_upscaled_images
    python manage.py use_upscaled_images --apply --exclude b047_s03_0,b047_s05_0
    python manage.py use_upscaled_images --revert --apply
"""
import shutil
from pathlib import Path

from django.conf import settings
from django.core.management.base import BaseCommand, CommandError
from django.db import transaction
from PIL import Image

from quiz.models import Question

OLD, NEW = "_asl.jpeg", "_2x.jpg"


class Command(BaseCommand):
    help = "Savol rasmlarini tiniqlashtirilgan (_2x) nusxaga almashtirish yoki qaytarish"

    def add_arguments(self, parser):
        parser.add_argument("--dir", default="savollar/rasmlar_2x", help="Tayyor _2x.jpg nusxalar papkasi")
        parser.add_argument("--exclude", default="", help="Asli qoladigan rasmlar, vergul bilan (masalan b047_s03_0)")
        parser.add_argument("--revert", action="store_true", help="_2x dan yana _asl ga qaytarish")
        parser.add_argument("--apply", action="store_true", help="O'zgarishni yozish (aks holda faqat hisobot)")

    def handle(self, *args, **opts):
        media = Path(settings.MEDIA_ROOT)
        skip = {s.strip() for s in opts["exclude"].split(",") if s.strip()}
        frm, to = (NEW, OLD) if opts["revert"] else (OLD, NEW)
        qs = Question.objects.filter(image__startswith="questions/", image__endswith=frm)
        plan, missing, skipped = [], [], []
        for q in qs.only("id", "image"):
            base = Path(q.image.name).name[: -len(frm)]
            if base in skip:
                skipped.append(base)
                continue
            target = f"questions/{base}{to}"
            if opts["revert"]:
                ok = (media / target).is_file()
            else:
                src = Path(opts["dir"]) / f"{base}{NEW}"
                ok = src.is_file() and self._valid(src, media / q.image.name)
            (plan if ok else missing).append((q, target, base))

        w = self.stdout.write
        w(f"{'Qaytariladi' if opts['revert'] else 'Almashtiriladi'}: {len(plan)}, "
          f"asli qoladi (--exclude): {len(skipped)}, nusxa yo'q/yaroqsiz: {len(missing)}")
        for _, _, base in missing[:20]:
            w(f"  yo'q/yaroqsiz: {base}")
        unknown = skip - set(skipped)
        if unknown:
            w(self.style.WARNING(f"--exclude da bazada topilmaganlar: {', '.join(sorted(unknown))}"))
        if not opts["apply"]:
            w("Hech narsa o'zgarmadi (--apply bilan yoziladi).")
            return
        if missing and not opts["revert"]:
            raise CommandError("Ba'zi nusxalar yo'q yoki yaroqsiz — avval ularni tayyorlang yoki --exclude qiling.")

        if not opts["revert"]:
            for _, target, base in plan:
                dst = media / target
                if not dst.exists():
                    shutil.copy2(Path(opts["dir"]) / f"{base}{NEW}", dst)
        with transaction.atomic():
            for q, target, _ in plan:
                Question.objects.filter(pk=q.pk).update(image=target)
        w(self.style.SUCCESS(f"Tayyor: {len(plan)} ta savol yangilandi."))

    @staticmethod
    def _valid(src, orig):
        """Nusxa ochiladi va aslidan aynan 2 barobar kattami."""
        try:
            with Image.open(src) as a, Image.open(orig) as b:
                a.verify()
                return a.size == (b.width * 2, b.height * 2)
        except (OSError, ValueError):
            return False
