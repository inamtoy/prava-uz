from datetime import timedelta

from django.core.cache import cache
from django.test import TestCase
from django.utils import timezone
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from accounts.models import User
from quiz.models import Answer, Theme, Topic
from results.models import Exam
from results.tests import make_questions

PASSWORD = "Kuchli-parol-2026"


class ApiTestBase(TestCase):
    @classmethod
    def setUpTestData(cls):
        cls.user = User.objects.create_user("ali", "ali@example.com", PASSWORD, first_name="Ali")
        cls.other = User.objects.create_user("vali", "vali@example.com", PASSWORD)
        cls.topic = Topic.objects.create(name="1-bilet", slug="bilet-1", order=1)
        cls.topic2 = Topic.objects.create(name="2-bilet", slug="bilet-2", order=2)
        make_questions(cls.topic, 15)
        make_questions(cls.topic2, 15, start=100)

    def setUp(self):
        cache.clear()  # throttling hisoblagichi
        self.client = APIClient()

    def auth(self, user=None):
        token, _ = Token.objects.get_or_create(user=user or self.user)
        self.client.credentials(HTTP_AUTHORIZATION=f"Token {token.key}")


class AuthApiTests(ApiTestBase):
    def test_register_returns_token(self):
        r = self.client.post("/api/v1/auth/register/", {
            "first_name": "Nodira", "username": "nodira", "email": "Nodira@Example.com", "password": PASSWORD,
        }, format="json")
        self.assertEqual(r.status_code, 201, r.content)
        user = User.objects.get(username="nodira")
        self.assertEqual(r.json()["token"], Token.objects.get(user=user).key)
        self.assertEqual(user.email, "nodira@example.com")
        self.assertNotEqual(user.password, PASSWORD)

    def test_register_validation_in_uzbek(self):
        r = self.client.post("/api/v1/auth/register/", {
            "first_name": "X", "username": "x2", "email": "ali@example.com", "password": PASSWORD,
        }, format="json")
        self.assertEqual(r.status_code, 400)
        self.assertIn("email", r.json()["errors"])
        self.assertIn("allaqachon", r.json()["error"])

    def test_login_with_email_or_username(self):
        for login in ("ali", "ali@example.com"):
            r = self.client.post("/api/v1/auth/login/", {"login": login, "password": PASSWORD}, format="json")
            self.assertEqual(r.status_code, 200)
            self.assertEqual(r.json()["user"]["username"], "ali")

    def test_login_wrong_password(self):
        r = self.client.post("/api/v1/auth/login/", {"login": "ali", "password": "xato"}, format="json")
        self.assertEqual(r.status_code, 401)

    def test_protected_endpoints_need_token(self):
        for url in ("/api/v1/me/", "/api/v1/topics/", "/api/v1/stats/", "/api/v1/exams/"):
            self.assertEqual(self.client.get(url).status_code, 401, url)

    def test_logout_revokes_token(self):
        self.auth()
        self.assertEqual(self.client.post("/api/v1/auth/logout/").status_code, 200)
        self.assertFalse(Token.objects.filter(user=self.user).exists())
        self.assertEqual(self.client.get("/api/v1/me/").status_code, 401)


class SessionApiTests(ApiTestBase):
    def start_exam(self):
        r = self.client.post("/api/v1/exams/")
        self.assertIn(r.status_code, (200, 201), r.content)
        return r.json()

    def correct_id(self, item):
        from quiz.models import Answer
        return Answer.objects.get(question_id=item["question_id"], is_correct=True).pk

    def wrong_id(self, item):
        from quiz.models import Answer
        return Answer.objects.filter(question_id=item["question_id"], is_correct=False).first().pk

    def post_answer(self, sid, item, answer_id):
        return self.client.post(f"/api/v1/sessions/{sid}/answer/",
                                {"question_id": item["question_id"], "answer_id": answer_id}, format="json")

    def test_topics_with_progress(self):
        self.auth()
        data = self.client.get("/api/v1/topics/").json()
        self.assertEqual([t["slug"] for t in data], ["bilet-1", "bilet-2"])
        self.assertEqual(data[0]["question_count"], 15)
        self.assertEqual(data[0]["progress"], 0)

    def test_session_hides_correct_answer_until_answered(self):
        self.auth()
        exam = self.start_exam()
        self.assertEqual(len(exam["items"]), 20)
        item = exam["items"][0]
        self.assertNotIn("correct_answer_id", item)
        self.assertNotIn("is_correct", str(item["answers"]))

        r = self.post_answer(exam["id"], item, self.wrong_id(item))
        self.assertEqual(r.status_code, 200)
        self.assertFalse(r.json()["is_correct"])
        self.assertEqual(r.json()["correct_answer_id"], self.correct_id(item))
        self.assertIn("time_left", r.json())

        again = self.client.get(f"/api/v1/sessions/{exam['id']}/").json()["items"][0]
        self.assertTrue(again["answered"])
        self.assertEqual(again["correct_answer_id"], self.correct_id(item))

    def test_first_answer_is_final(self):
        self.auth()
        exam = self.start_exam()
        item = exam["items"][0]
        self.post_answer(exam["id"], item, self.wrong_id(item))
        r = self.post_answer(exam["id"], item, self.correct_id(item))
        self.assertFalse(r.json()["is_correct"])

    def test_full_exam_flow_pass(self):
        self.auth()
        exam = self.start_exam()
        for i, item in enumerate(exam["items"]):
            answer_id = self.correct_id(item) if i < 18 else self.wrong_id(item)
            self.assertEqual(self.post_answer(exam["id"], item, answer_id).status_code, 200)
        r = self.client.post(f"/api/v1/sessions/{exam['id']}/finish/")
        self.assertEqual(r.status_code, 200)
        res = r.json()
        self.assertEqual(res["score"], 18)
        self.assertTrue(res["is_passed"])
        self.assertEqual(len(res["mistakes"]), 2)
        self.assertEqual(self.client.get(f"/api/v1/sessions/{exam['id']}/result/").json()["score"], 18)

    def test_resume_open_exam(self):
        self.auth()
        first = self.start_exam()
        second = self.client.post("/api/v1/exams/")
        self.assertEqual(second.status_code, 200)
        self.assertTrue(second.json()["resumed"])
        self.assertEqual(second.json()["id"], first["id"])
        self.assertEqual(self.client.get("/api/v1/exams/").json()["current"]["id"], first["id"])

    def test_foreign_session_404(self):
        self.auth()
        exam = self.start_exam()
        self.auth(self.other)
        for url in (f"/api/v1/sessions/{exam['id']}/", f"/api/v1/sessions/{exam['id']}/result/"):
            self.assertEqual(self.client.get(url).status_code, 404)
        r = self.post_answer(exam["id"], exam["items"][0], self.correct_id(exam["items"][0]))
        self.assertEqual(r.status_code, 404)

    def test_expired_exam_rejects_answer(self):
        self.auth()
        exam = self.start_exam()
        Exam.objects.filter(pk=exam["id"]).update(started_at=timezone.now() - timedelta(minutes=26))
        item = exam["items"][0]
        r = self.post_answer(exam["id"], item, self.correct_id(item))
        self.assertEqual(r.status_code, 409)
        self.assertTrue(r.json()["expired"])
        self.assertEqual(Exam.objects.get(pk=exam["id"]).status, Exam.STATUS_EXPIRED)

    def test_answer_from_other_question_rejected(self):
        self.auth()
        exam = self.start_exam()
        a, b = exam["items"][0], exam["items"][1]
        r = self.post_answer(exam["id"], a, self.correct_id(b))
        self.assertEqual(r.status_code, 400)

    def test_practice_and_stats(self):
        self.auth()
        r = self.client.post("/api/v1/topics/bilet-1/practice/")
        self.assertEqual(r.status_code, 201)
        practice = r.json()
        self.assertEqual(practice["mode"], "practice")
        self.assertIsNone(practice["time_left"])
        for item in practice["items"][:10]:
            self.post_answer(practice["id"], item, self.correct_id(item))
        self.client.post(f"/api/v1/sessions/{practice['id']}/finish/")
        st = self.client.get("/api/v1/stats/").json()
        self.assertEqual(st["practice_count"], 1)
        self.assertEqual(st["practiced_topics"][0]["percent"], 100)
        self.assertEqual(self.client.get("/api/v1/topics/").json()[0]["progress"], round(10 * 100 / 15))


class HomeApiTests(ApiTestBase):
    def test_home_requires_auth(self):
        self.assertEqual(self.client.get("/api/v1/home/").status_code, 401)

    def test_home_and_mistakes_flow(self):
        self.auth()
        r = self.client.get("/api/v1/home/")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.data["mistakes_count"], 0)
        self.assertIsNone(r.data["current"])
        self.assertEqual(r.data["daily"]["goal"], 20)
        self.assertEqual(len(r.data["daily"]["week"]), 7)
        self.assertEqual(len(r.data["daily"]["calendar_week"]), 7)
        self.assertEqual(r.data["goal_choices"], [10, 20, 30, 50])

        self.assertEqual(self.client.post("/api/v1/mistakes/").status_code, 400)

        practice = self.client.post(f"/api/v1/topics/{self.topic.slug}/practice/").data
        item = practice["items"][0]
        wrong = next(a for a in item["answers"] if not self._is_correct(a["id"]))
        self.client.post(f"/api/v1/sessions/{practice['id']}/answer/",
                         {"question_id": item["question_id"], "answer_id": wrong["id"]}, format="json")

        r = self.client.get("/api/v1/home/")
        self.assertEqual(r.data["mistakes_count"], 1)
        self.assertEqual(r.data["daily"]["today"], 1)
        self.assertEqual(r.data["current"]["id"], practice["id"])
        self.assertEqual(r.data["current"]["answered_count"], 1)

        m = self.client.post("/api/v1/mistakes/")
        self.assertEqual(m.status_code, 201)
        self.assertEqual(m.data["mode"], "mistakes")
        self.assertEqual([i["question_id"] for i in m.data["items"]], [item["question_id"]])
        self.assertNotIn("correct_answer_id", m.data["items"][0])

    def _answer_all(self, session, count=None):
        for item in session["items"][:count]:
            self.client.post(f"/api/v1/sessions/{session['id']}/answer/",
                             {"question_id": item["question_id"], "answer_id": item["answers"][0]["id"]}, format="json")

    def test_next_ticket(self):
        self.auth()
        r = self.client.get("/api/v1/home/")
        self.assertEqual((r.data["tickets_solved"], r.data["tickets_total"]), (0, 2))
        self.assertEqual(r.data["next_ticket"], {
            "slug": "bilet-1", "name": "1-bilet", "number": 1, "question_count": 15, "session": None,
        })

        # Yarim qolgan bilet: davom ettirish uchun sessiya va yechilganlar soni
        practice = self.client.post(f"/api/v1/topics/{self.topic.slug}/practice/").data
        self._answer_all(practice, 4)
        nt = self.client.get("/api/v1/home/").data["next_ticket"]
        self.assertEqual(nt["slug"], "bilet-1")
        self.assertEqual(nt["session"], {"id": practice["id"], "answered_count": 4, "total_questions": 15})

        # Hamma savolga javob berilgan (yakunlanmagan bo'lsa ham) — keyingi bilet
        self._answer_all(practice)
        nt = self.client.get("/api/v1/home/").data["next_ticket"]
        self.assertEqual((nt["slug"], nt["session"]), ("bilet-2", None))
        self.assertEqual(self.client.get("/api/v1/home/").data["tickets_solved"], 1)

        # Yakunlangan mashq — bilet yechilgan; hammasi tugasa None
        p2 = self.client.post(f"/api/v1/topics/{self.topic2.slug}/practice/").data
        self.client.post(f"/api/v1/sessions/{p2['id']}/finish/")
        r = self.client.get("/api/v1/home/")
        self.assertIsNone(r.data["next_ticket"])
        self.assertEqual(r.data["tickets_solved"], 2)

        # Boshqa foydalanuvchining progressi aralashmaydi
        self.auth(self.other)
        self.assertEqual(self.client.get("/api/v1/home/").data["next_ticket"]["slug"], "bilet-1")

    def test_calendar_week(self):
        from datetime import date
        from results import services
        week = services.daily_progress(self.user, today=date(2026, 12, 15))["calendar_week"]  # seshanba
        self.assertEqual([d["label"] for d in week], ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"])
        self.assertEqual(week[0]["date"], date(2026, 12, 14))
        self.assertEqual([d["is_today"] for d in week], [False, True] + [False] * 5)
        self.assertEqual([d["is_future"] for d in week], [False, False] + [True] * 5)

    def test_daily_goal(self):
        self.auth()
        r = self.client.post("/api/v1/me/goal/", {"daily_goal": 50}, format="json")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.data["daily"]["goal"], 50)
        self.assertEqual(self.client.get("/api/v1/me/").data["daily_goal"], 50)
        self.assertEqual(self.client.get("/api/v1/me/").data["daily_goal_choices"], [10, 20, 30, 50])
        self.assertEqual(self.client.post("/api/v1/me/goal/", {"daily_goal": 3}, format="json").status_code, 400)

    @staticmethod
    def _is_correct(answer_id):
        from quiz.models import Answer
        return Answer.objects.get(pk=answer_id).is_correct


class AppVersionApiTests(ApiTestBase):
    def setUp(self):
        super().setUp()
        import tempfile
        from django.test import override_settings
        self._tmp = tempfile.TemporaryDirectory()
        self._override = override_settings(MEDIA_ROOT=self._tmp.name)
        self._override.enable()

    def tearDown(self):
        self._override.disable()
        self._tmp.cleanup()

    def _release(self, code, required=False):
        from django.core.files.base import ContentFile
        from api.models import AppRelease
        r = AppRelease(version_code=code, version_name=f"0.{code}.0", notes=f"v{code}", is_required=required)
        r.apk.save(f"p{code}.apk", ContentFile(b"apk" * 10), save=True)
        return r

    def test_no_release(self):
        self.assertEqual(self.client.get("/api/v1/app/version/").data, {"latest": None})

    def test_latest_release_public(self):
        self._release(2)
        self._release(3)
        r = self.client.get("/api/v1/app/version/?current=2")
        self.assertEqual(r.status_code, 200)
        latest = r.data["latest"]
        self.assertEqual((latest["version_code"], latest["version_name"], latest["notes"]), (3, "0.3.0", "v3"))
        self.assertTrue(latest["apk_url"].startswith("http://testserver/media/app/"))
        self.assertEqual(latest["size"], 30)
        self.assertFalse(latest["required"])

    def test_required_if_any_skipped_release_required(self):
        self._release(2, required=True)
        self._release(3)
        self.assertTrue(self.client.get("/api/v1/app/version/?current=1").data["latest"]["required"])
        self.assertFalse(self.client.get("/api/v1/app/version/?current=2").data["latest"]["required"])

    def test_publish_apk_command(self):
        import io
        import tempfile
        from pathlib import Path
        from django.core.management import call_command, CommandError
        from api.models import AppRelease
        with tempfile.TemporaryDirectory() as d:
            apk = Path(d) / "app.apk"
            apk.write_bytes(b"x" * 100)
            call_command("publish_apk", str(apk), "--code", "5", "--name", "0.5.0", "--notes", "Yangi", stdout=io.StringIO())
            rel = AppRelease.objects.get()
            self.assertEqual((rel.version_code, rel.notes, rel.apk.size), (5, "Yangi", 100))
            with self.assertRaises(CommandError):  # kichik yoki teng versiya rad etiladi
                call_command("publish_apk", str(apk), "--code", "5", "--name", "0.5.0")


class ProfileApiTests(ApiTestBase):
    def test_update_profile_partial(self):
        self.auth()
        r = self.client.post("/api/v1/me/", {"show_in_leaderboard": False}, format="json")
        self.assertEqual(r.status_code, 200)
        self.assertEqual((r.data["first_name"], r.data["email"], r.data["show_in_leaderboard"]),
                         ("Ali", "ali@example.com", False))
        r = self.client.post("/api/v1/me/", {"first_name": "Alisher", "email": "vali@example.com"}, format="json")
        self.assertEqual(r.status_code, 400)
        self.assertIn("email", r.data["errors"])
        r = self.client.post("/api/v1/me/", {"first_name": "Alisher"}, format="json")
        self.assertEqual(r.data["first_name"], "Alisher")
        self.assertFalse(r.data["show_in_leaderboard"])  # berilmagan maydon o'zgarmadi

    def test_change_password(self):
        self.auth()
        r = self.client.post("/api/v1/me/password/", {"old_password": "xato", "new_password": "Yangi-parol-2026"}, format="json")
        self.assertEqual(r.status_code, 400)
        self.assertIn("old_password", r.data["errors"])
        r = self.client.post("/api/v1/me/password/", {"old_password": PASSWORD, "new_password": "123"}, format="json")
        self.assertEqual(r.status_code, 400)
        self.assertIn("new_password", r.data["errors"])
        r = self.client.post("/api/v1/me/password/", {"old_password": PASSWORD, "new_password": "Yangi-parol-2026"}, format="json")
        self.assertEqual(r.status_code, 200)
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password("Yangi-parol-2026"))
        self.assertEqual(self.client.get("/api/v1/me/").status_code, 200)  # token amal qilaveradi

    def test_leaderboard(self):
        self.auth()
        r = self.client.get("/api/v1/leaderboard/")
        self.assertEqual(r.status_code, 200)
        self.assertEqual((r.data["top"], r.data["me"], r.data["my_correct"]), ([], None, 0))
        practice = self.client.post(f"/api/v1/topics/{self.topic.slug}/practice/").data
        from quiz.models import Answer
        item = practice["items"][0]
        ok = Answer.objects.get(question_id=item["question_id"], is_correct=True)
        self.client.post(f"/api/v1/sessions/{practice['id']}/answer/",
                         {"question_id": item["question_id"], "answer_id": ok.pk}, format="json")
        r = self.client.get("/api/v1/leaderboard/")
        self.assertEqual(r.data["top"], [{"rank": 1, "name": "Ali", "correct": 1, "is_me": True}])
        self.assertEqual(r.data["me"], {"rank": 1, "correct": 1})


class LibraryApiTests(ApiTestBase):
    def setUp(self):
        super().setUp()
        self.auth()
        self.q = self.topic.questions.first()

    def test_requires_token(self):
        self.client.credentials()
        for path in ("saved/", "questions/search/?q=savol"):
            self.assertEqual(self.client.get(f"/api/v1/{path}").status_code, 401)

    def test_save_list_and_practice(self):
        self.assertEqual(self.client.post("/api/v1/saved/").status_code, 400)
        r = self.client.post(f"/api/v1/questions/{self.q.pk}/save/", {"saved": True}, format="json")
        self.assertEqual(r.json(), {"ok": True, "is_saved": True})
        self.assertEqual(self.client.get("/api/v1/home/").json()["saved_count"], 1)
        data = self.client.get("/api/v1/saved/").json()
        self.assertEqual(data["results"][0]["question_id"], self.q.pk)
        session = self.client.post("/api/v1/saved/")
        self.assertEqual(session.status_code, 201)
        self.assertEqual(session.json()["mode"], "saved")
        self.assertTrue(session.json()["items"][0]["is_saved"])
        bad = self.client.post(f"/api/v1/questions/{self.q.pk}/save/", {"saved": "x"}, format="json")
        self.assertEqual(bad.status_code, 400)

    def test_search_hides_answers_during_exam(self):
        row = self.client.get("/api/v1/questions/search/", {"q": str(self.q.pk)}).json()["results"][0]
        self.assertEqual(row["correct_answer_id"], self.q.answers.get(is_correct=True).pk)
        self.client.post("/api/v1/exams/")
        data = self.client.get("/api/v1/questions/search/", {"q": str(self.q.pk)}).json()
        self.assertTrue(data["answers_hidden"])
        self.assertNotIn("correct_answer_id", data["results"][0])
        self.assertNotIn("explanation", data["results"][0])

    def test_answer_order_is_stable_within_session(self):
        # "Javob ..." matni variantga ishora deb hisoblanadi (aralashtirilmaydi) — oddiy matn qo'yamiz
        for a in Answer.objects.filter(question__topic=self.topic):
            a.text = f"Matn {a.pk}"
            a.save(update_fields=["text"])
        session = self.client.post("/api/v1/topics/bilet-1/practice/").json()
        again = self.client.get(f"/api/v1/sessions/{session['id']}/").json()
        self.assertEqual(session["items"], again["items"])
        self.assertTrue(any([a["id"] for a in i["answers"]] != sorted(a["id"] for a in i["answers"]) for i in again["items"]))

    def test_report(self):
        url = f"/api/v1/questions/{self.q.pk}/report/"
        self.assertEqual(len(self.client.get(url).json()["reasons"]), 5)
        self.assertEqual(self.client.post(url, {"reason": "bad"}, format="json").status_code, 400)
        self.assertEqual(self.client.post(url, {"reason": "image"}, format="json").status_code, 200)

    def test_exam_date(self):
        day = timezone.localdate() + timedelta(days=10)
        r = self.client.post("/api/v1/me/exam-date/", {"exam_date": day.isoformat()}, format="json")
        self.assertEqual(r.json()["exam_days_left"], 10)
        self.assertEqual(self.client.get("/api/v1/home/").json()["exam_days_left"], 10)
        past = self.client.post("/api/v1/me/exam-date/", {"exam_date": "2020-01-01"}, format="json")
        self.assertEqual(past.status_code, 400)
        cleared = self.client.post("/api/v1/me/exam-date/", {"exam_date": None}, format="json")
        self.assertIsNone(cleared.json()["exam_date"])


class ThemeApiTests(ApiTestBase):
    def test_list_practice_and_resume_name(self):
        theme = Theme.objects.create(name="Yoʻl belgilari", slug="belgilar", order=1)
        self.topic.questions.update(theme=theme)
        self.assertEqual(self.client.get("/api/v1/themes/").status_code, 401)
        self.auth()
        row = self.client.get("/api/v1/themes/").json()[0]
        self.assertEqual((row["slug"], row["solved"], row["progress"]), ("belgilar", 0, 0))
        r = self.client.post("/api/v1/themes/belgilar/practice/")
        self.assertEqual(r.status_code, 201)
        session = r.json()
        self.assertEqual((session["mode"], session["topic"]), ("theme", "Yoʻl belgilari"))
        item = session["items"][0]
        self.client.post(f"/api/v1/sessions/{session['id']}/answer/",
                         {"question_id": item["question_id"], "answer_id": item["answers"][0]["id"]}, format="json")
        self.assertEqual(self.client.get("/api/v1/home/").json()["current"]["topic"], "Yoʻl belgilari")
        self.assertEqual(self.client.post("/api/v1/themes/yoq/practice/").status_code, 404)


class SignApiTests(ApiTestBase):
    def test_signs(self):
        self.assertEqual(self.client.get("/api/v1/signs/").status_code, 401)
        self.auth()
        with self.assertNumQueries(1):  # faqat token
            data = self.client.get("/api/v1/signs/").json()
        self.assertEqual(len(data["groups"]), 7)
        sign = data["groups"][0]["signs"][0]
        self.assertEqual(sign["code"], "1.1")
        self.assertTrue(sign["images"][0]["url"].startswith("http"))
        self.assertTrue(data["credits"][0]["license"])
