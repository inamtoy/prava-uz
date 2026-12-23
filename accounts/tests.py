from datetime import timedelta

from django.contrib.auth import get_user
from django.test import TestCase
from django.urls import reverse
from django.utils import timezone

from .models import LoginThrottle, User


class AccountTests(TestCase):
    def test_register_logs_user_in(self):
        resp = self.client.post(reverse("register"), {
            "first_name": "Ali",
            "username": "ali",
            "email": "Ali@Example.com",
            "password1": "Kuchli-parol-2026",
            "password2": "Kuchli-parol-2026",
        })
        self.assertRedirects(resp, reverse("topic_list"))
        user = User.objects.get(username="ali")
        self.assertEqual(user.email, "ali@example.com")
        self.assertEqual(user.role, User.ROLE_STUDENT)
        self.assertFalse(user.is_staff)
        self.assertEqual(get_user(self.client).pk, user.pk)

    def test_register_rejects_duplicate_email(self):
        User.objects.create_user("vali", "vali@example.com", "Kuchli-parol-2026")
        resp = self.client.post(reverse("register"), {
            "first_name": "V", "username": "vali2", "email": "VALI@example.com",
            "password1": "Kuchli-parol-2026", "password2": "Kuchli-parol-2026",
        })
        self.assertEqual(resp.status_code, 200)
        self.assertContains(resp, "allaqachon")

    def test_login_with_email(self):
        User.objects.create_user("bek", "bek@example.com", "Kuchli-parol-2026")
        resp = self.client.post(reverse("login"), {"username": "bek@example.com", "password": "Kuchli-parol-2026"})
        self.assertRedirects(resp, reverse("profile"))
        self.assertTrue(get_user(self.client).is_authenticated)

    def test_login_with_username(self):
        User.objects.create_user("bek", "bek@example.com", "Kuchli-parol-2026")
        resp = self.client.post(reverse("login"), {"username": "bek", "password": "Kuchli-parol-2026"})
        self.assertRedirects(resp, reverse("profile"))

    def test_wrong_password_rejected(self):
        User.objects.create_user("bek", "bek@example.com", "Kuchli-parol-2026")
        resp = self.client.post(reverse("login"), {"username": "bek@example.com", "password": "xato"})
        self.assertEqual(resp.status_code, 200)
        self.assertFalse(get_user(self.client).is_authenticated)

    def test_password_is_hashed(self):
        user = User.objects.create_user("bek", "bek@example.com", "Kuchli-parol-2026")
        self.assertNotEqual(user.password, "Kuchli-parol-2026")
        self.assertTrue(user.password.startswith("pbkdf2_sha256$"))
        self.assertTrue(user.check_password("Kuchli-parol-2026"))

    def test_logout_requires_post(self):
        user = User.objects.create_user("bek", "bek@example.com", "Kuchli-parol-2026")
        self.client.force_login(user)
        self.assertEqual(self.client.get(reverse("logout")).status_code, 405)
        self.assertRedirects(self.client.post(reverse("logout")), reverse("home"))


class RoleBasedLoginTests(TestCase):
    """Yagona login: admin -> /admin/, o'quvchi -> profil; next faqat ruxsat etilgan bo'lsa."""

    PASSWORD = "Kuchli-parol-2026"

    def setUp(self):
        self.student = User.objects.create_user("talaba", "talaba@example.com", self.PASSWORD)
        self.admin = User.objects.create_user("boss", "boss@example.com", self.PASSWORD, role=User.ROLE_ADMIN)
        self.root = User.objects.create_superuser("root", "root@example.com", self.PASSWORD)

    def login(self, username, next_url=None):
        url = reverse("login") + (f"?next={next_url}" if next_url else "")
        data = {"username": username, "password": self.PASSWORD}
        if next_url:
            data["next"] = next_url
        return self.client.post(url, data)

    def test_student_login_goes_to_profile(self):
        self.assertRedirects(self.login("talaba"), reverse("profile"))

    def test_admin_login_goes_to_admin(self):
        self.assertRedirects(self.login("boss"), reverse("admin:index"))

    def test_superuser_login_goes_to_admin(self):
        self.assertEqual(self.root.role, User.ROLE_ADMIN)  # createsuperuser -> role=admin
        self.assertRedirects(self.login("root@example.com"), reverse("admin:index"))

    def test_student_next_admin_is_ignored(self):
        self.assertRedirects(self.login("talaba", "/admin/"), reverse("profile"))

    def test_student_next_site_page_is_kept(self):
        self.assertRedirects(self.login("talaba", "/mavzular/"), reverse("topic_list"))

    def test_admin_next_admin_page_is_kept(self):
        self.assertRedirects(self.login("boss", "/admin/quiz/question/"), "/admin/quiz/question/")

    def test_external_next_is_ignored(self):
        self.assertRedirects(self.login("talaba", "https://evil.com/"), reverse("profile"))
        self.client.logout()
        self.assertRedirects(self.login("boss", "https://evil.com/admin/"), reverse("admin:index"))

    def test_admin_login_page_redirects_to_unified_login(self):
        resp = self.client.get("/admin/login/?next=/admin/quiz/question/")
        self.assertRedirects(resp, reverse("login") + "?next=%2Fadmin%2Fquiz%2Fquestion%2F", fetch_redirect_response=False)

    def test_guest_admin_goes_to_login_with_next(self):
        resp = self.client.get("/admin/", follow=True)
        self.assertEqual(resp.redirect_chain[-1][0], reverse("login") + "?next=%2Fadmin%2F")
        self.assertTemplateUsed(resp, "accounts/login.html")
        self.assertNotContains(resp, 'id="login-form"')  # Django admin login formasi emas

    def test_student_admin_goes_to_profile_with_message(self):
        self.client.force_login(self.student)
        resp = self.client.get("/admin/", follow=True)
        self.assertEqual(resp.redirect_chain[-1][0], reverse("profile"))
        self.assertContains(resp, "faqat administratorlar kira oladi")

    def test_logged_in_login_page_redirects_by_role(self):
        self.client.force_login(self.student)
        self.assertRedirects(self.client.get(reverse("login")), reverse("profile"))
        self.assertRedirects(self.client.get(reverse("register")), reverse("profile"))
        self.client.force_login(self.admin)
        self.assertRedirects(self.client.get(reverse("login")), reverse("admin:index"))
        self.assertRedirects(self.client.get(reverse("register")), reverse("admin:index"))

    def test_admin_can_use_student_side(self):
        self.client.force_login(self.admin)
        self.assertEqual(self.client.get(reverse("topic_list")).status_code, 200)
        self.assertEqual(self.client.get(reverse("exam_start")).status_code, 200)
        self.assertContains(self.client.get(reverse("profile")), "Boshqaruv paneli")

    def test_admin_logout_goes_home(self):
        self.client.force_login(self.admin)
        self.assertRedirects(self.client.post(reverse("admin:logout")), reverse("home"))

    def test_register_cannot_create_admin(self):
        resp = self.client.post(reverse("register"), {
            "first_name": "Hiyla", "username": "hiyla", "email": "hiyla@example.com",
            "password1": self.PASSWORD, "password2": self.PASSWORD,
            "role": "admin", "is_staff": "on", "is_superuser": "on",
        })
        self.assertEqual(resp.status_code, 302)
        user = User.objects.get(username="hiyla")
        self.assertEqual(user.role, User.ROLE_STUDENT)
        self.assertFalse(user.is_staff or user.is_superuser or user.is_admin_role)

    def test_role_change_syncs_is_staff(self):
        self.student.role = User.ROLE_ADMIN
        self.student.save()
        self.student.refresh_from_db()
        self.assertTrue(self.student.is_staff and self.student.is_superuser)
        self.student.role = User.ROLE_STUDENT
        self.student.save()
        self.student.refresh_from_db()
        self.assertFalse(self.student.is_staff or self.student.is_superuser)


class LoginLockoutTests(TestCase):
    """5 ta xato parol -> shu login + IP uchun 15 daqiqa blok; sayt va API bitta hisoblagichda."""

    PASSWORD = "Kuchli-parol-2026"

    @classmethod
    def setUpTestData(cls):
        cls.user = User.objects.create_user("bek", "bek@example.com", cls.PASSWORD)

    def login(self, password, username="bek", **headers):
        return self.client.post(reverse("login"), {"username": username, "password": password}, **headers)

    def api_login(self, password, **headers):
        return self.client.post("/api/v1/auth/login/", {"login": "bek", "password": password}, **headers)

    def fail(self, times, **kwargs):
        for _ in range(times):
            self.login("xato", **kwargs)

    def logged_in(self):
        return get_user(self.client).is_authenticated

    def test_locked_after_five_failures_even_with_right_password(self):
        self.fail(5)
        self.assertContains(self.login(self.PASSWORD), "Juda koʻp xato urinish. 15 daqiqadan")
        self.assertFalse(self.logged_in())

    def test_four_failures_do_not_lock_and_success_resets(self):
        self.fail(4)
        self.assertEqual(self.login(self.PASSWORD).status_code, 302)
        self.client.logout()
        self.fail(4)
        self.assertEqual(self.login(self.PASSWORD).status_code, 302)

    def test_lock_expires(self):
        self.fail(5)
        past = timezone.now() - timedelta(minutes=16)
        LoginThrottle.objects.update(started_at=past, locked_until=past + timedelta(minutes=15))
        self.assertEqual(self.login(self.PASSWORD).status_code, 302)

    def test_old_failures_are_forgotten(self):
        self.fail(4)
        LoginThrottle.objects.update(started_at=timezone.now() - timedelta(minutes=16))
        self.fail(1)
        self.assertEqual(self.login(self.PASSWORD).status_code, 302)

    def test_username_case_does_not_bypass(self):
        for name in ("bek", "BEK", "Bek", " bek", "bEk"):
            self.login("xato", username=name)
        self.login(self.PASSWORD)
        self.assertFalse(self.logged_in())

    def test_other_ip_is_not_locked(self):
        self.fail(5, HTTP_X_REAL_IP="10.0.0.1")
        self.assertEqual(self.login(self.PASSWORD, HTTP_X_REAL_IP="10.0.0.2").status_code, 302)

    def test_forged_forwarded_for_does_not_bypass(self):
        for i in range(5):
            self.login("xato", HTTP_X_REAL_IP="10.0.0.1", HTTP_X_FORWARDED_FOR=f"1.1.1.{i}, 10.0.0.1")
        self.login(self.PASSWORD, HTTP_X_REAL_IP="10.0.0.1", HTTP_X_FORWARDED_FOR="9.9.9.9, 10.0.0.1")
        self.assertFalse(self.logged_in())

    def test_many_usernames_from_one_ip_are_locked(self):
        with self.settings(LOGIN_MAX_FAILURES_PER_IP=6):
            for i in range(6):
                self.login("xato", username=f"user{i}")
            self.login(self.PASSWORD)
        self.assertFalse(self.logged_in())

    def test_api_shares_counter_with_site(self):
        self.fail(3)
        for _ in range(2):
            self.assertEqual(self.api_login("xato").status_code, 401)
        resp = self.api_login(self.PASSWORD)
        self.assertEqual(resp.status_code, 429)
        self.assertIn("Juda koʻp xato urinish", resp.json()["error"])
        self.login(self.PASSWORD)
        self.assertFalse(self.logged_in())


class ExamDateTests(TestCase):
    def setUp(self):
        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.client.force_login(self.user)
        self.today = timezone.localdate()

    def _set(self, value):
        resp = self.client.post(reverse("account_settings"), {"action": "exam_date", "exam_date": value})
        self.user.refresh_from_db()
        return resp

    def test_set_show_and_clear(self):
        self.assertContains(self.client.get(reverse("home")), "Imtihon sanasini belgilang")
        self._set((self.today + timedelta(days=39)).isoformat())
        self.assertEqual(self.user.exam_days_left, 39)
        self.assertContains(self.client.get(reverse("home")), "Imtihongacha 39 kun")
        self._set("")
        self.assertIsNone(self.user.exam_date)

    def test_rejects_past_far_and_invalid(self):
        for value in ((self.today - timedelta(days=1)).isoformat(), "2999-01-01", "abc"):
            self.assertEqual(self._set(value).status_code, 200)
            self.assertIsNone(self.user.exam_date)

    def test_today_and_past_date(self):
        self.user.exam_date = self.today
        self.assertEqual(self.user.exam_days_left, 0)
        self.user.exam_date = self.today - timedelta(days=1)
        self.assertIsNone(self.user.exam_days_left)
