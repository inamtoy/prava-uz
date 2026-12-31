"""Bazadagi savollarni biletlarga qayta bo'ladi: har biletda TICKET_QUESTION_COUNT ta faol savol.

Savollar, javoblar, izohlar, mavzular va imtihon tarixi saqlanadi — faqat savolning bileti (`topic`) o'zgaradi.
Tartib o'zgarmaydi (bilet, keyin ID); nofaol savol o'z o'rnidagi biletga tushadi, lekin hisobga kirmaydi.
Ortiqcha bo'sh biletlar o'chiriladi.

Eski mashqlar endi bitta biletga to'g'ri kelmaydi, shuning uchun ularning `topic` i bo'shatiladi. Yechilgan
biletlar baribir hisoblanadi: `ticket_progress` savollar bo'yicha ham tekshiradi.

    python manage.py regroup_tickets          # faqat ko'rsatadi
    python manage.py regroup_tickets --apply  # bazaga yozadi (avval zaxira oling)
"""

from django.conf import settings
from django.core.management.base import BaseCommand, CommandError
from django.db import transaction

from quiz.models import Question, Topic
from quiz.utils import split_tickets
from results.models import Exam


class Command(BaseCommand):
    help = "Savollarni biletlarga qayta bo'ladi (har biletda TICKET_QUESTION_COUNT ta faol savol)."

    def add_arguments(self, parser):
        parser.add_argument("--apply", action="store_true", help="Bazaga yozish (busiz faqat ko'rsatadi)")

    @transaction.atomic
    def handle(self, *args, apply=False, **options):
        size = settings.TICKET_QUESTION_COUNT
        topics = {t.slug: t for t in Topic.objects.select_for_update()}
        custom = [t.name for t in topics.values() if t.slug != f"bilet-{t.order}"]
        if custom:
            raise CommandError(f"Qo'lda qo'shilgan biletlar bor, avval ularni ko'rib chiqing: {', '.join(custom)}")

        questions = Question.objects.order_by("topic__order", "id").only("id", "topic", "is_active")
        tickets = list(split_tickets(questions, size, lambda q: q.is_active))
        changed = []
        for number, group in enumerate(tickets, start=1):
            slug = f"bilet-{number}"
            topic = topics.pop(slug, None) or Topic(slug=slug, name=f"{number}-bilet", order=number)
            if topic.pk is None and apply:
                topic.save()
            for q in group:
                if topic.pk is None or q.topic_id != topic.pk:
                    q.topic = topic
                    changed.append(q)

        last = sum(q.is_active for q in tickets[-1]) if tickets else 0
        self.stdout.write(
            f"{len(tickets)} ta bilet, {size} tadan faol savol (oxirgisida {last} ta). "
            f"Bileti o'zgaradi: {len(changed)} ta savol, ortiqcha biletlar: {len(topics)} ta."
        )
        if not apply:
            self.stdout.write("Hech narsa yozilmadi. Yozish uchun: --apply")
            return
        if changed:
            Question.objects.bulk_update(changed, ["topic"], batch_size=500)
            detached = Exam.objects.filter(topic__isnull=False).update(topic=None)
            self.stdout.write(f"Eski bilet raqami olib tashlangan mashqlar: {detached} ta.")
        extra = Topic.objects.filter(pk__in=[t.pk for t in topics.values()])
        if Question.objects.filter(topic__in=extra).exists():  # CASCADE savollarni o'chirib yubormasin
            raise CommandError("Ortiqcha biletlarda savol qolib ketdi — hech narsa o'zgartirilmadi.")
        extra.delete()
        self.stdout.write(self.style.SUCCESS("Tayyor."))
