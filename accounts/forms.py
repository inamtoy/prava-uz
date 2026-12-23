from datetime import timedelta

from django import forms
from django.contrib.auth.forms import AuthenticationForm, PasswordChangeForm, UserCreationForm
from django.utils import timezone

from . import lockout
from .models import User


class BootstrapMixin:
    def _style_fields(self):
        for field in self.fields.values():
            field.widget.attrs.setdefault("class", "form-control form-control-lg")

    def full_clean(self):
        super().full_clean()
        for name in self.errors:
            if name in self.fields:
                widget = self.fields[name].widget
                widget.attrs["class"] = widget.attrs.get("class", "") + " is-invalid"


class RegisterForm(BootstrapMixin, UserCreationForm):
    first_name = forms.CharField(label="Ismingiz", max_length=150)
    email = forms.EmailField(label="Email")

    class Meta:
        model = User
        fields = ("first_name", "username", "email")
        labels = {"username": "Foydalanuvchi nomi (login)"}
        help_texts = {"username": "Faqat harflar, raqamlar va @/./+/-/_ belgilar."}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["password1"].label = "Parol"
        self.fields["password2"].label = "Parolni takrorlang"
        self.fields["password2"].help_text = "Tekshirish uchun parolni yana bir bor kiriting."
        self.fields["password1"].help_text = "Kamida 8 ta belgi, faqat raqamlardan iborat boʻlmasin."
        self._style_fields()

    def clean_email(self):
        email = self.cleaned_data["email"].strip().lower()
        if User.objects.filter(email__iexact=email).exists():
            raise forms.ValidationError("Bu email bilan allaqachon roʻyxatdan oʻtilgan.")
        return email


class LoginForm(BootstrapMixin, AuthenticationForm):
    error_messages = {
        "invalid_login": "Login (yoki email) yoki parol notoʻgʻri.",
        "inactive": "Bu akkaunt faol emas.",
    }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["username"].label = "Login yoki email"
        self.fields["password"].label = "Parol"
        self._style_fields()

    def clean(self):
        username, password = self.cleaned_data.get("username"), self.cleaned_data.get("password")
        if not username or not password:
            return super().clean()
        message = lockout.locked_message(self.request, username)
        if message:  # parol tekshirilmaydi — to'g'ri parol ham blokni ochmaydi
            raise forms.ValidationError(message, code="locked")
        try:
            data = super().clean()
        except forms.ValidationError:
            lockout.record_failure(self.request, username)
            raise
        lockout.reset(self.request, username)
        return data


class ProfileForm(BootstrapMixin, forms.ModelForm):
    """Profil sozlamalari: ism, email, reytingda ko'rinish."""

    first_name = forms.CharField(label="Ismingiz", max_length=150)
    email = forms.EmailField(label="Email")

    class Meta:
        model = User
        fields = ("first_name", "email", "show_in_leaderboard")
        labels = {"show_in_leaderboard": "Haftalik reytingda (TOP-10) ismim koʻrinsin"}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._style_fields()
        self.fields["show_in_leaderboard"].widget.attrs["class"] = "form-check-input"

    def clean_email(self):
        email = self.cleaned_data["email"].strip().lower()
        if User.objects.filter(email__iexact=email).exclude(pk=self.instance.pk).exists():
            raise forms.ValidationError("Bu email boshqa foydalanuvchiga tegishli.")
        return email


class ExamDateForm(BootstrapMixin, forms.ModelForm):
    """Imtihon sanasi: bo'sh — olib tashlash; o'tgan sana qabul qilinmaydi."""

    MAX_DAYS = 730

    class Meta:
        model = User
        fields = ("exam_date",)
        labels = {"exam_date": "Imtihon sanasi"}
        widgets = {"exam_date": forms.DateInput(format="%Y-%m-%d", attrs={"type": "date"})}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["exam_date"].input_formats = ["%Y-%m-%d"]
        self.fields["exam_date"].error_messages["invalid"] = "Sanani toʻgʻri kiriting."
        today = timezone.localdate()
        self.fields["exam_date"].widget.attrs.update(
            min=today.isoformat(), max=(today + timedelta(days=self.MAX_DAYS)).isoformat()
        )
        self._style_fields()

    def clean_exam_date(self):
        value = self.cleaned_data["exam_date"]
        today = timezone.localdate()
        if value and value < today:
            raise forms.ValidationError("Bu sana oʻtib ketgan.")
        if value and value > today + timedelta(days=self.MAX_DAYS):
            raise forms.ValidationError("Sana juda uzoq: koʻpi bilan 2 yil.")
        return value


class PasswordForm(BootstrapMixin, PasswordChangeForm):
    error_messages = {
        **PasswordChangeForm.error_messages,
        "password_incorrect": "Joriy parol notoʻgʻri.",
        "password_mismatch": "Yangi parollar bir xil emas.",
    }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["old_password"].label = "Joriy parol"
        self.fields["new_password1"].label = "Yangi parol"
        self.fields["new_password2"].label = "Yangi parolni takrorlang"
        self.fields["new_password1"].help_text = "Kamida 8 ta belgi, faqat raqamlardan iborat boʻlmasin."
        self.fields["new_password2"].help_text = ""
        self._style_fields()
