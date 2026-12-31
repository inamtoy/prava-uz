"""Prava Quiz loyihasi sozlamalari."""

import sys
from pathlib import Path

from decouple import Csv, config
from django.templatetags.static import static
from django.urls import reverse_lazy
from django.utils.text import format_lazy

BASE_DIR = Path(__file__).resolve().parent.parent

SECRET_KEY = config("SECRET_KEY", default="django-insecure-dev-only-change-me")
DEBUG = config("DEBUG", default=False, cast=bool)
ALLOWED_HOSTS = config("ALLOWED_HOSTS", default="127.0.0.1,localhost", cast=Csv())

INSTALLED_APPS = [
    # unfold django.contrib.admin dan OLDIN turishi shart (admin.site ni almashtiradi)
    "unfold",
    "unfold.contrib.filters",
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "accounts",
    "quiz",
    "results",
    "rest_framework",
    "rest_framework.authtoken",
    "api",
]

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "config.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [BASE_DIR / "templates"],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "config.wsgi.application"

# Ma'lumotlar bazasi: DB_ENGINE=postgres (asosiy) yoki sqlite (lokal tez ishga tushirish).
# `manage.py test` sukut bo'yicha SQLite'da ishlaydi (tezlik uchun); Postgres'da sinash: TEST_DB_ENGINE=postgres.
DB_ENGINE = config("DB_ENGINE", default="sqlite")
RUNNING_TESTS = len(sys.argv) > 1 and sys.argv[1] == "test"
if RUNNING_TESTS:
    DB_ENGINE = config("TEST_DB_ENGINE", default="sqlite")

if DB_ENGINE == "postgres":
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql",
            "NAME": config("DB_NAME", default="prava_uz"),
            "USER": config("DB_USER", default="prava"),
            "PASSWORD": config("DB_PASSWORD", default=""),
            "HOST": config("DB_HOST", default="localhost"),
            "PORT": config("DB_PORT", default="5432"),
            "CONN_MAX_AGE": config("DB_CONN_MAX_AGE", default=60, cast=int),
        }
    }
else:
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.sqlite3",
            "NAME": BASE_DIR / "db.sqlite3",
        }
    }

AUTH_USER_MODEL = "accounts.User"
AUTHENTICATION_BACKENDS = ["accounts.backends.EmailOrUsernameBackend"]

AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

LANGUAGE_CODE = "uz"
# unfold o'zbekcha katalogsiz keladi — tarjimalar locale/uz/ da (tools/compile_messages.py)
LOCALE_PATHS = [BASE_DIR / "locale"]
TIME_ZONE = "Asia/Tashkent"
USE_I18N = True
USE_TZ = True

STATIC_URL = "static/"
STATICFILES_DIRS = [BASE_DIR / "static"]
STATIC_ROOT = BASE_DIR / "staticfiles"

MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

LOGIN_URL = "login"
LOGIN_REDIRECT_URL = "profile"  # amalda rolga qarab: accounts.views.redirect_url_for
LOGOUT_REDIRECT_URL = "home"

# Admin panel manzili. Serverda .env da taxmin qilib bo'lmaydigan qiymat (masalan boshqaruv-x7k2...); testlar doim "admin/".
ADMIN_URL = ("admin" if RUNNING_TESTS else config("ADMIN_URL", default="admin").strip("/") or "admin") + "/"

# Kirishga urinishlarni cheklash (accounts/lockout.py)
LOGIN_MAX_FAILURES = 5  # bitta login + bitta IP
LOGIN_MAX_FAILURES_PER_IP = 50  # bitta IP, barcha loginlar (mobil operatorlarda ko'p odam bitta IP ortida)
LOGIN_LOCK_SECONDS = 15 * 60

# Imtihon qoidalari
EXAM_QUESTION_COUNT = 20
EXAM_DURATION_SECONDS = 25 * 60
EXAM_MAX_MISTAKES = 2
TICKET_QUESTION_COUNT = 20  # biletdagi faol savollar soni; o'zgarsa: manage.py regroup_tickets --apply
PRACTICE_QUESTION_COUNT = 20
MISTAKES_CLEAR_STREAK = 2  # "Xatolarim": savol ketma-ket shuncha marta to'g'ri yechilsa ro'yxatdan chiqadi

if not DEBUG:
    SECURE_SSL_REDIRECT = config("SECURE_SSL_REDIRECT", default=True, cast=bool)
    # Domen/HTTPS hali yo'q bo'lsa (sayt IP orqali HTTP'da) .env da SECURE_COOKIES=False — aks holda login ishlamaydi
    SESSION_COOKIE_SECURE = config("SECURE_COOKIES", default=True, cast=bool)
    CSRF_COOKIE_SECURE = SESSION_COOKIE_SECURE
    SECURE_HSTS_SECONDS = config("SECURE_HSTS_SECONDS", default=31536000, cast=int)
    SECURE_HSTS_INCLUDE_SUBDOMAINS = True
    SECURE_HSTS_PRELOAD = True
    SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")
    CSRF_TRUSTED_ORIGINS = config("CSRF_TRUSTED_ORIGINS", default="", cast=Csv())
    if not RUNNING_TESTS:
        # Fayl nomida hash (main.3f2a1c.css) — nginx uzoq muddat keshlay oladi; collectstatic shart
        STORAGES = {
            "default": {"BACKEND": "django.core.files.storage.FileSystemStorage"},
            "staticfiles": {"BACKEND": "django.contrib.staticfiles.storage.ManifestStaticFilesStorage"},
        }


# ---------------------------------------------------------------------------
# Admin panel (django-unfold) — saytdagi "Yo'l belgisi" dizayni (static/css/admin.css)
# ---------------------------------------------------------------------------
UNFOLD = {
    "SITE_TITLE": "Prava Quiz boshqaruv paneli",
    "SITE_HEADER": "Prava Quiz",
    "SITE_SUBHEADER": "Boshqaruv paneli",
    "SITE_URL": "/",
    "SITE_ICON": lambda request: static("img/logo.svg"),
    "SITE_SYMBOL": "traffic",
    "SITE_FAVICONS": [{"rel": "icon", "type": "image/svg+xml", "href": lambda request: static("img/logo.svg")}],
    "SHOW_HISTORY": True,
    "SHOW_VIEW_ON_SITE": False,
    "DASHBOARD_CALLBACK": "results.dashboard.dashboard_callback",
    "STYLES": [lambda request: static("css/admin.css")],
    "BORDER_RADIUS": "8px",
    "COLORS": {
        # "Yo'l belgisi" dizayn tizimi (sayt bilan bir xil, static/css/main.css :root):
        # primary — axborot belgisi ko'ki #0055A4 (600), base — neytral kulranglar (matn #14171A).
        # Qorong'i rejimdagi ochroq ko'k va qolgan tokenlar — static/css/admin.css da.
        "base": {
            "50": "#F7F8F9", "100": "#F3F4F5", "200": "#E2E4E7", "300": "#C7CBD0",
            "400": "#A6ACB3", "500": "#7D848C", "600": "#5E656D", "700": "#454B52",
            "800": "#30353B", "900": "#1F2327", "950": "#14171A",
        },
        "primary": {
            "50": "#E7EFF8", "100": "#CFE0F1", "200": "#A3C4E6", "300": "#6FA2D6",
            "400": "#3A7FC3", "500": "#0B63B3", "600": "#0055A4", "700": "#004588",
            "800": "#00376C", "900": "#002A52", "950": "#001B36",
        },
    },
    "SIDEBAR": {
        "show_search": True,
        "show_all_applications": False,
        "navigation": [
            {
                "title": "Asosiy",
                "items": [
                    {"title": "Boshqaruv paneli", "icon": "dashboard", "link": reverse_lazy("admin:index")},
                ],
            },
            {
                "title": "Kontent",
                "items": [
                    {"title": "Biletlar", "icon": "menu_book", "link": reverse_lazy("admin:quiz_topic_changelist")},
                    {"title": "Mavzular", "icon": "category", "link": reverse_lazy("admin:quiz_theme_changelist")},
                    {"title": "Savollar", "icon": "help", "link": reverse_lazy("admin:quiz_question_changelist"),
                     "active": lambda request: request.path.startswith(str(reverse_lazy("admin:quiz_question_changelist")))
                     and request.GET.get("rasm") != "bor"},
                    {"title": "Rasmlar", "icon": "image", "link": format_lazy("{}?rasm=bor", reverse_lazy("admin:quiz_question_changelist")),
                     "active": lambda request: request.GET.get("rasm") == "bor"},
                    {"title": "Xabarlar", "icon": "flag", "link": reverse_lazy("admin:quiz_questionreport_changelist")},
                ],
            },
            {
                "title": "Natijalar",
                "items": [
                    {"title": "Imtihonlar", "icon": "assignment", "link": reverse_lazy("admin:results_exam_changelist")},
                ],
            },
            {
                "title": "Foydalanuvchilar",
                "items": [
                    {"title": "Foydalanuvchilar", "icon": "group", "link": reverse_lazy("admin:accounts_user_changelist"),
                     "active": lambda request: request.path.startswith(str(reverse_lazy("admin:accounts_user_changelist")))
                     and request.GET.get("role__exact") != "admin"},
                    {"title": "Adminlar", "icon": "shield_person",
                     "link": format_lazy("{}?role__exact=admin", reverse_lazy("admin:accounts_user_changelist")),
                     "active": lambda request: request.GET.get("role__exact") == "admin"},
                ],
            },
            {
                "title": "Sayt",
                "items": [
                    {"title": "Saytni ochish", "icon": "open_in_new", "link": "/", "active": False},
                ],
            },
        ],
    },
}

# Mobil ilova (Flutter) API — /api/v1/. Token autentifikatsiya, sessiya/CSRF ishlatilmaydi.
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": ["rest_framework.authentication.TokenAuthentication"],
    "DEFAULT_PERMISSION_CLASSES": ["rest_framework.permissions.IsAuthenticated"],
    "DEFAULT_RENDERER_CLASSES": ["rest_framework.renderers.JSONRenderer"],
    "DEFAULT_THROTTLE_RATES": {"anon": "30/min"},
    # Bitta proksi (nginx): X-Forwarded-For ning faqat oxirgi, nginx yozgan qiymatiga ishoniladi
    "NUM_PROXIES": 1,
}
