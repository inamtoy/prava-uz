from django.conf import settings
from django.db import models


class Topic(models.Model):
    name = models.CharField("nomi", max_length=200)
    slug = models.SlugField("slug", max_length=200, unique=True)
    description = models.TextField("tavsif", blank=True)
    order = models.PositiveIntegerField("tartib", default=0)

    class Meta:
        db_table = "mavzular"
        ordering = ["order", "name"]
        verbose_name = "bilet"
        verbose_name_plural = "biletlar"

    def __str__(self):
        return self.name


class Theme(models.Model):
    """Savol mavzusi (yo'l belgilari, chorrahalar...). `Topic` — bilet; har savolning bileti ham, mavzusi ham bor."""

    name = models.CharField("nomi", max_length=200)
    slug = models.SlugField("slug", max_length=200, unique=True)
    order = models.PositiveIntegerField("tartib", default=0)

    class Meta:
        db_table = "savol_mavzulari"
        ordering = ["order", "name"]
        verbose_name = "mavzu"
        verbose_name_plural = "mavzular"

    def __str__(self):
        return self.name


class Question(models.Model):
    topic = models.ForeignKey(Topic, on_delete=models.CASCADE, related_name="questions", verbose_name="bilet")
    theme = models.ForeignKey(Theme, on_delete=models.SET_NULL, null=True, blank=True, related_name="questions", verbose_name="mavzu")
    text = models.TextField("savol matni")
    image = models.ImageField("rasm", upload_to="questions/", blank=True, null=True)
    explanation = models.TextField("izoh", blank=True)
    is_active = models.BooleanField("faol", default=True)
    created_at = models.DateTimeField("yaratilgan", auto_now_add=True)

    class Meta:
        db_table = "savollar"
        ordering = ["topic__order", "id"]
        verbose_name = "savol"
        verbose_name_plural = "savollar"

    def __str__(self):
        return self.text[:80]


class Answer(models.Model):
    question = models.ForeignKey(Question, on_delete=models.CASCADE, related_name="answers", verbose_name="savol")
    text = models.CharField("javob matni", max_length=500)
    is_correct = models.BooleanField("toʻgʻri mi", default=False)

    class Meta:
        db_table = "javoblar"
        ordering = ["id"]
        verbose_name = "javob"
        verbose_name_plural = "javoblar"

    def __str__(self):
        return self.text


class SavedQuestion(models.Model):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="saved_questions", verbose_name="foydalanuvchi")
    question = models.ForeignKey(Question, on_delete=models.CASCADE, related_name="saves", verbose_name="savol")
    created_at = models.DateTimeField("saqlangan", auto_now_add=True)

    class Meta:
        db_table = "saqlangan_savollar"
        ordering = ["-created_at", "-id"]
        constraints = [models.UniqueConstraint(fields=["user", "question"], name="saqlangan_savol_yagona")]
        verbose_name = "saqlangan savol"
        verbose_name_plural = "saqlangan savollar"

    def __str__(self):
        return f"{self.user_id} / {self.question_id}"


class QuestionReport(models.Model):
    """O'quvchining savoldagi xato haqidagi xabari. Bir savolga bitta ochiq xabar — qayta yuborilsa yangilanadi."""

    REASON_CHOICES = [
        ("answer", "Toʻgʻri javob xato belgilangan"),
        ("image", "Rasm savolga mos emas"),
        ("text", "Matnda xato bor"),
        ("explanation", "Izoh tushunarsiz yoki xato"),
        ("other", "Boshqa"),
    ]
    COMMENT_MAX = 500

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="question_reports", verbose_name="foydalanuvchi")
    question = models.ForeignKey(Question, on_delete=models.CASCADE, related_name="reports", verbose_name="savol")
    reason = models.CharField("sabab", max_length=20, choices=REASON_CHOICES)
    comment = models.CharField("izoh", max_length=COMMENT_MAX, blank=True)
    is_resolved = models.BooleanField("koʻrib chiqilgan", default=False)
    created_at = models.DateTimeField("yuborilgan", auto_now_add=True)

    class Meta:
        db_table = "savol_xabarlari"
        ordering = ["is_resolved", "-created_at"]
        constraints = [
            models.UniqueConstraint(fields=["user", "question"], condition=models.Q(is_resolved=False), name="savolga_bitta_ochiq_xabar")
        ]
        verbose_name = "savol haqida xabar"
        verbose_name_plural = "savollar haqida xabarlar"

    def __str__(self):
        return f"#{self.question_id}: {self.get_reason_display()}"
