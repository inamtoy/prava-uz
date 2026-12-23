from django.contrib.auth.models import AbstractUser, UserManager as BaseUserManager
from django.db import models
from django.utils import timezone


class UserManager(BaseUserManager):
    def create_superuser(self, username, email=None, password=None, **extra_fields):
        extra_fields.setdefault("role", User.ROLE_ADMIN)
        return super().create_superuser(username, email, password, **extra_fields)


class User(AbstractUser):
    ROLE_STUDENT = "student"
    ROLE_ADMIN = "admin"
    ROLE_CHOICES = [(ROLE_STUDENT, "Oʻquvchi"), (ROLE_ADMIN, "Admin")]

    email = models.EmailField("email", unique=True)
    role = models.CharField("rol", max_length=20, choices=ROLE_CHOICES, default=ROLE_STUDENT)
    DAILY_GOAL_CHOICES = [(10, "10 ta savol"), (20, "20 ta savol"), (30, "30 ta savol"), (50, "50 ta savol")]
    daily_goal = models.PositiveSmallIntegerField("kunlik maqsad", choices=DAILY_GOAL_CHOICES, default=20)
    show_in_leaderboard = models.BooleanField(
        "reytingda koʻrinish", default=True, help_text="Oʻchirilsa, haftalik TOP-10 da ismi chiqmaydi"
    )

    exam_date = models.DateField("imtihon sanasi", null=True, blank=True)

    @property
    def exam_days_left(self):
        """Imtihongacha necha kun (bugun — 0). Sana qo'yilmagan yoki o'tib ketgan bo'lsa None."""
        if self.exam_date is None:
            return None
        days = (self.exam_date - timezone.localdate()).days
        return days if days >= 0 else None

    @property
    def display_name(self):
        return self.first_name or self.username

    objects = UserManager()

    class Meta:
        db_table = "foydalanuvchilar"
        verbose_name = "foydalanuvchi"
        verbose_name_plural = "foydalanuvchilar"

    def save(self, *args, **kwargs):
        # Rol — yagona manba: admin roli panelga to'liq kirish huquqini beradi
        # (is_superuser va is_staff roldan hosil bo'ladi; createsuperuser role="admin" qo'yadi).
        self.is_superuser = self.role == self.ROLE_ADMIN
        self.is_staff = self.is_admin_role
        super().save(*args, **kwargs)

    @property
    def is_admin_role(self):
        return self.role == self.ROLE_ADMIN or self.is_superuser


class LoginThrottle(models.Model):
    """Xato kirish urinishlari hisoblagichi (accounts/lockout.py). Kalit — xesh: login va IP ochiq saqlanmaydi."""

    key = models.CharField(max_length=64, unique=True)
    failures = models.PositiveIntegerField(default=0)
    started_at = models.DateTimeField(db_index=True)
    locked_until = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "kirish_urinishlari"
