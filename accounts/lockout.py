"""Kirishga urinishlarni cheklash (parol terib topishga qarshi) — sayt va API uchun bitta hisoblagich.

Hisoblagich bazada: gunicorn workerlari har xil jarayon, LocMemCache ular orasida umumiy emas.
Mavjud bo'lmagan loginlar ham sanaladi — blok xabari akkaunt borligini oshkor qilmaydi.
"""

import hashlib
import math
from datetime import timedelta

from django.conf import settings
from django.db import transaction
from django.utils import timezone

from .models import LoginThrottle


def client_ip(request):
    """nginx X-Real-IP ni har doim o'zi yozadi; X-Forwarded-For boshini klient soxtalashtira oladi."""
    return request.META.get("HTTP_X_REAL_IP") or request.META.get("REMOTE_ADDR", "")


def _key(*parts):
    return hashlib.sha256("\n".join(parts).encode()).hexdigest()


def _account_key(request, username):
    return _key("account", client_ip(request), str(username).strip().lower())


def _limits(request, username):
    return {
        _account_key(request, username): settings.LOGIN_MAX_FAILURES,
        _key("ip", client_ip(request)): settings.LOGIN_MAX_FAILURES_PER_IP,
    }


def locked_message(request, username):
    """Bloklangan bo'lsa — foydalanuvchiga xabar, aks holda bo'sh satr."""
    now = timezone.now()
    until = (
        LoginThrottle.objects.filter(key__in=_limits(request, username), locked_until__gt=now)
        .order_by("-locked_until").values_list("locked_until", flat=True).first()
    )
    if until is None:
        return ""
    minutes = math.ceil((until - now).total_seconds() / 60)
    return f"Juda koʻp xato urinish. {minutes} daqiqadan keyin qayta urinib koʻring."


def record_failure(request, username):
    now = timezone.now()
    window = timedelta(seconds=settings.LOGIN_LOCK_SECONDS)
    # Eskirgan qatorlar (oynasi ham, bloki ham tugagan) — jadval o'sib ketmasin
    LoginThrottle.objects.filter(started_at__lt=now - window).exclude(locked_until__gt=now).delete()
    for key, limit in _limits(request, username).items():
        with transaction.atomic():
            LoginThrottle.objects.get_or_create(key=key, defaults={"started_at": now})
            row = LoginThrottle.objects.select_for_update().filter(key=key).first()
            if row is None:  # boshqa so'rov shu orada tozalagan
                continue
            row.failures += 1
            if row.failures >= limit:
                row.locked_until = now + window
            row.save()


def reset(request, username):
    """Muvaffaqiyatli kirish: faqat shu akkaunt hisoblagichi tozalanadi (IP niki emas)."""
    LoginThrottle.objects.filter(key=_account_key(request, username)).delete()
