import io

from django.test import TestCase
from django.urls import reverse

from accounts.models import User

from . import library
from .models import Answer, Question, QuestionReport, SavedQuestion, Theme, Topic
from .utils import shuffled_answers, theme_key


class QuestionAdminTests(TestCase):
    def setUp(self):
        self.admin = User.objects.create_user("boss", "boss@example.com", "parol12345", role="admin")
        self.client.force_login(self.admin)
        self.topic = Topic.objects.create(name="Belgilar", slug="belgilar")
        self.url = reverse("admin:quiz_question_add")

    def _payload(self, correct_flags, texts=None):
        texts = texts or ["A", "B", "C", "D"]
        data = {
            "topic": self.topic.pk,
            "text": "Savol?",
            "explanation": "",
            "is_active": "on",
            "answers-TOTAL_FORMS": "4",
            "answers-INITIAL_FORMS": "0",
            "answers-MIN_NUM_FORMS": "0",
            "answers-MAX_NUM_FORMS": "4",
        }
        for i, text in enumerate(texts):
            data[f"answers-{i}-text"] = text
            if correct_flags[i]:
                data[f"answers-{i}-is_correct"] = "on"
        return data

    def test_admin_role_sets_is_staff(self):
        self.assertTrue(self.admin.is_staff)
        student = User.objects.create_user("s", "s@example.com", "parol12345")
        self.assertFalse(student.is_staff)

    def test_valid_question_with_four_answers(self):
        resp = self.client.post(self.url, self._payload([True, False, False, False]))
        self.assertEqual(resp.status_code, 302)
        q = Question.objects.get()
        self.assertEqual(q.answers.count(), 4)
        self.assertEqual(q.answers.filter(is_correct=True).count(), 1)

    def test_two_correct_answers_rejected(self):
        resp = self.client.post(self.url, self._payload([True, True, False, False]))
        self.assertEqual(resp.status_code, 200)
        self.assertContains(resp, "Aynan bitta javob")
        self.assertFalse(Question.objects.exists())

    def test_no_correct_answer_rejected(self):
        resp = self.client.post(self.url, self._payload([False, False, False, False]))
        self.assertContains(resp, "Aynan bitta javob")

    def test_single_answer_rejected(self):
        resp = self.client.post(self.url, self._payload([True, False, False, False], ["A", "", "", ""]))
        self.assertContains(resp, "kamida 2 ta javob")


class SeedDataTests(TestCase):
    def test_seed_imports_excel_and_is_idempotent(self):
        import tempfile

        from django.core.management import call_command
        from django.db.models import Count, Q

        with tempfile.TemporaryDirectory() as media, self.settings(MEDIA_ROOT=media, DEBUG=True):
            err = io.StringIO()
            call_command("seed_data", stdout=io.StringIO(), stderr=err)
            call_command("seed_data", stdout=io.StringIO(), stderr=io.StringIO())
            # 1357 faol savol 20 tadan: 67 ta to'liq bilet + 17 savolli oxirgi bilet
            self.assertEqual(Topic.objects.count(), 68)
            self.assertEqual(Topic.objects.get(slug="bilet-1").name, "1-bilet")
            active = list(
                Topic.objects.annotate(n=Count("questions", filter=Q(questions__is_active=True)))
                .order_by("order").values_list("n", flat=True)
            )
            self.assertEqual(active[:-1], [20] * 67)
            self.assertEqual(active[-1], 17)
            # 1382 qator, 95-bilet 4-savolda to'g'ri javob belgilanmagan — o'tkazib yuboriladi
            self.assertEqual(Question.objects.count(), 1381)
            self.assertIn("95-bilet, 4-savol", err.getvalue())
            counts = Question.objects.annotate(
                n=Count("answers"), ok=Count("answers", filter=Q(answers__is_correct=True))
            )
            self.assertFalse(counts.filter(Q(n__lt=2) | Q(n__gt=4)).exists())
            self.assertFalse(counts.exclude(ok=1).exists())
            self.assertEqual(Question.objects.exclude(image="").exclude(image=None).count(), 901)
            # rasmi PDFda yo'qolgan savollar nofaol
            self.assertEqual(Question.objects.filter(is_active=False).count(), 24)
            first = Question.objects.filter(topic__slug="bilet-1").order_by("id").first()
            self.assertEqual(first.image.name, "questions/b001_s01_0.jpeg")
            self.assertTrue(first.answers.get(is_correct=True).text.startswith("“Nogiron”"))
            self.assertEqual(User.objects.get(username="demo").exams.count(), 3)
            self.assertTrue(User.objects.get(username="admin").is_staff)


class RegroupTicketsTests(TestCase):
    """Biletlar 15 talikdan 20 talikka o'tkaziladi: savollar, tarix va yechilgan biletlar saqlanadi."""

    def setUp(self):
        from results import services
        from results.tests import make_questions

        self.services = services
        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.topics = [Topic.objects.create(name=f"{n}-bilet", slug=f"bilet-{n}", order=n) for n in range(1, 5)]
        for i, topic in enumerate(self.topics):
            make_questions(topic, 15, start=i * 100)
        self.ids = list(Question.objects.order_by("id").values_list("id", flat=True))

    def _run(self, *args):
        from django.core.management import call_command

        with self.settings(TICKET_QUESTION_COUNT=20):
            call_command("regroup_tickets", *args, stdout=io.StringIO())

    def _solve(self, topic):
        exam = self.services.start_practice(self.user, topic)
        for item in exam.items.select_related("question"):
            self.services.save_answer(exam, item.question_id, item.question.answers.get(is_correct=True).pk)
        return self.services.finish_exam(exam)

    def test_regroups_and_keeps_questions(self):
        Question.objects.filter(pk=self.ids[3]).update(is_active=False)
        self._run("--apply")
        # Nofaol savol birinchi biletda qoladi, lekin 20 taga kirmaydi
        sizes = [t.questions.count() for t in Topic.objects.order_by("order")]
        self.assertEqual(sizes, [21, 20, 19])
        self.assertEqual(list(Question.objects.order_by("topic__order", "id").values_list("id", flat=True)), self.ids)

    def test_dry_run_changes_nothing(self):
        self._run()
        self.assertEqual([t.questions.count() for t in Topic.objects.order_by("order")], [15] * 4)

    def test_history_and_solved_tickets_survive(self):
        exams = [self._solve(t) for t in self.topics[:2]]  # 30 ta savol: yangi 1-bilet to'liq, 2-bilet yarim
        self._run("--apply")
        progress = self.services.ticket_progress(self.user)
        self.assertEqual((progress["solved"], progress["total"]), (1, 3))
        self.assertEqual(progress["next"]["slug"], "bilet-2")
        exams[0].refresh_from_db()
        self.assertIsNone(exams[0].topic)
        self.assertEqual((exams[0].score, exams[0].items.count()), (15, 15))
        # Qayta ishga tushirilsa yangi mashqlarning bileti saqlanadi
        new = self._solve(Topic.objects.get(slug="bilet-2"))
        self._run("--apply")
        new.refresh_from_db()
        self.assertEqual(new.topic.slug, "bilet-2")


class UzApostropheTests(TestCase):
    def test_apostrophes_normalized(self):
        from quiz.xlsx_import import uz_apostrophes

        self.assertEqual(uz_apostrophes("to`g'ri ta'sir bo`lgan"), "toʻgʻri taʼsir boʻlgan")


class SeedDataProductionTests(TestCase):
    def test_production_skips_demo_and_refuses_reset(self):
        import tempfile

        from django.core.management import call_command
        from django.core.management.base import CommandError

        with tempfile.TemporaryDirectory() as media, self.settings(MEDIA_ROOT=media, DEBUG=False):
            call_command("seed_data", stdout=io.StringIO(), stderr=io.StringIO())
            self.assertFalse(User.objects.filter(username__in=["admin", "demo"]).exists())
            self.assertGreaterEqual(Question.objects.count(), 50)
            with self.assertRaises(CommandError):
                call_command("seed_data", "--reset", stdout=io.StringIO())
            self.assertGreaterEqual(Question.objects.count(), 50)
            call_command("seed_data", "--demo", stdout=io.StringIO(), stderr=io.StringIO())
            self.assertTrue(User.objects.filter(username="demo").exists())


class PracticeFlowTests(TestCase):
    def setUp(self):
        from results.tests import make_questions

        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.client.force_login(self.user)
        self.topic = Topic.objects.create(name="Belgilar", slug="belgilar")
        make_questions(self.topic, 5)

    def test_topic_list_shows_counts(self):
        resp = self.client.get(reverse("topic_list"))
        self.assertContains(resp, "Belgilar")
        self.assertContains(resp, "5 ta savol")

    def test_practice_start_requires_post(self):
        self.assertEqual(self.client.get(reverse("practice_start", args=["belgilar"])).status_code, 405)

    def test_practice_flow(self):
        from results.models import Exam

        resp = self.client.post(reverse("practice_start", args=["belgilar"]))
        exam = Exam.objects.get(user=self.user)
        self.assertRedirects(resp, reverse("practice", args=[exam.pk]))
        page = self.client.get(reverse("practice", args=[exam.pk]))
        self.assertEqual(page.status_code, 200)
        # To'g'ri javob belgisi sahifada oldindan oshkor qilinmaydi
        self.assertNotContains(page, "answer-btn correct")
        self.assertNotContains(page, "is_correct")
        # Savollar xaritasi: har savolga bitta bosiladigan raqam
        self.assertContains(page, 'class="nav-num"', count=5)

        item = exam.items.select_related("question").first()
        wrong = item.question.answers.filter(is_correct=False).first()
        right = item.question.answers.get(is_correct=True)
        api = reverse("exam_answer", args=[exam.pk])
        data = self.client.post(api, {"question_id": item.question_id, "answer_id": wrong.pk}, content_type="application/json").json()
        self.assertEqual(data, {
            "ok": True, "is_correct": False, "selected_answer_id": wrong.pk,
            "correct_answer_id": right.pk, "explanation": item.question.explanation,
        })
        bad = self.client.post(api, {"question_id": item.question_id}, content_type="application/json")
        self.assertEqual(bad.status_code, 400)

        resp = self.client.post(reverse("exam_finish", args=[exam.pk]))
        self.assertRedirects(resp, reverse("result", args=[exam.pk]))
        exam.refresh_from_db()
        self.assertEqual(exam.status, Exam.STATUS_FINISHED)

    def test_foreign_practice_is_404(self):
        from results import services

        other = User.objects.create_user("vali", "vali@example.com", "Kuchli-parol-2026")
        exam = services.start_practice(other, self.topic)
        self.assertEqual(self.client.get(reverse("practice", args=[exam.pk])).status_code, 404)
        item = exam.items.first()
        resp = self.client.post(
            reverse("exam_answer", args=[exam.pk]),
            {"question_id": item.question_id, "answer_id": item.question.answers.first().pk},
            content_type="application/json",
        )
        self.assertEqual(resp.status_code, 404)

    def test_api_requires_csrf(self):
        from django.test import Client

        from results import services

        exam = services.start_practice(self.user, self.topic)
        client = Client(enforce_csrf_checks=True)
        client.force_login(self.user)
        item = exam.items.first()
        resp = client.post(
            reverse("exam_answer", args=[exam.pk]),
            {"question_id": item.question_id, "answer_id": item.question.answers.first().pk},
            content_type="application/json",
        )
        self.assertEqual(resp.status_code, 403)


class ExamFlowTests(TestCase):
    @classmethod
    def setUpTestData(cls):
        from results.tests import make_questions

        cls.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        cls.other = User.objects.create_user("vali", "vali@example.com", "Kuchli-parol-2026")
        topic = Topic.objects.create(name="Umumiy", slug="umumiy")
        make_questions(topic, 25)

    def setUp(self):
        self.client.force_login(self.user)

    def test_anonymous_redirected_to_login(self):
        self.client.logout()
        resp = self.client.get(reverse("exam_start"))
        self.assertRedirects(resp, reverse("login") + "?next=" + reverse("exam_start"))

    def test_full_exam_flow(self):
        from results.models import Exam

        self.assertContains(self.client.get(reverse("exam_start")), "Imtihonni boshlash")
        resp = self.client.post(reverse("exam_start"))
        exam = Exam.objects.get(user=self.user)
        self.assertRedirects(resp, reverse("exam", args=[exam.pk]))

        page = self.client.get(reverse("exam", args=[exam.pk]))
        self.assertEqual(page.status_code, 200)
        self.assertContains(page, 'class="question-card', count=20)
        self.assertContains(page, 'data-time-left="')
        self.assertNotContains(page, "answer-btn correct")

        api = reverse("exam_answer", args=[exam.pk])
        for i, item in enumerate(exam.items.select_related("question")):
            answers = item.question.answers.all()
            answer = answers.filter(is_correct=False).first() if i == 0 else answers.get(is_correct=True)
            data = self.client.post(api, {"question_id": item.question_id, "answer_id": answer.pk}, content_type="application/json").json()
            self.assertTrue(data["ok"])
            # Imtihonda ham to'g'ri/xato darrov qaytariladi (xato javob qizil ko'rsatiladi)
            self.assertEqual(data["is_correct"], i != 0)
            self.assertEqual(data["correct_answer_id"], answers.get(is_correct=True).pk)
            self.assertGreater(data["time_left"], 0)

        # Sahifa yangilansa o'sha savollar chiqadi, tanlangan javoblar saqlangan
        page = self.client.get(reverse("exam", args=[exam.pk]))
        self.assertContains(page, "nav-num answered", count=20)
        self.assertContains(page, "nav-num answered is-bad", count=1)  # 1-savol xato — qizil
        self.assertContains(page, "is-selected is-wrong", count=1)

        resp = self.client.post(reverse("exam_finish", args=[exam.pk]))
        self.assertRedirects(resp, reverse("result", args=[exam.pk]))
        exam.refresh_from_db()
        self.assertEqual(exam.score, 19)
        self.assertTrue(exam.is_passed)
        self.assertEqual(self.client.get(reverse("result", args=[exam.pk])).status_code, 200)
        # Yakunlangan imtihon sahifasi natijaga yo'naltiradi
        self.assertRedirects(self.client.get(reverse("exam", args=[exam.pk])), reverse("result", args=[exam.pk]))

    def test_start_twice_resumes(self):
        from results.models import Exam

        self.client.post(reverse("exam_start"))
        self.client.post(reverse("exam_start"))
        self.assertEqual(Exam.objects.filter(user=self.user).count(), 1)
        self.assertContains(self.client.get(reverse("exam_start")), "Davom ettirish")

    def test_answer_after_deadline_rejected(self):
        from datetime import timedelta

        from django.utils import timezone

        from results import services
        from results.models import Exam

        exam = services.start_exam(self.user)
        Exam.objects.filter(pk=exam.pk).update(started_at=timezone.now() - timedelta(minutes=26))
        item = exam.items.first()
        resp = self.client.post(
            reverse("exam_answer", args=[exam.pk]),
            {"question_id": item.question_id, "answer_id": item.question.answers.first().pk},
            content_type="application/json",
        )
        self.assertEqual(resp.status_code, 409)
        self.assertTrue(resp.json()["expired"])
        exam.refresh_from_db()
        self.assertEqual(exam.status, Exam.STATUS_EXPIRED)
        self.assertRedirects(self.client.get(reverse("exam", args=[exam.pk])), reverse("result", args=[exam.pk]))

    def test_foreign_exam_and_result_404(self):
        from results import services

        exam = services.start_exam(self.other)
        self.assertEqual(self.client.get(reverse("exam", args=[exam.pk])).status_code, 404)
        self.assertEqual(self.client.post(reverse("exam_finish", args=[exam.pk])).status_code, 404)
        services.finish_exam(exam)
        self.assertEqual(self.client.get(reverse("result", args=[exam.pk])).status_code, 404)


class QueryCountTests(TestCase):
    """N+1 yo'qligini tekshiradi: ma'lumot ko'paysa ham sahifadagi so'rovlar soni o'zgarmaydi."""

    def setUp(self):
        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.client.force_login(self.user)

    def _grow(self, topics, per_topic):
        from results import services
        from results.tests import make_questions

        start = Topic.objects.count()
        for i in range(start, start + topics):
            topic = Topic.objects.create(name=f"Mavzu {i}", slug=f"mavzu-{i}", order=i)
            make_questions(topic, per_topic, start=i * 100)
            topic.questions.update(theme=Theme.objects.create(name=topic.name, slug=topic.slug, order=i))
            practice = services.start_practice(self.user, topic)
            for item in practice.items.select_related("question")[:3]:
                services.save_answer(practice, item.question_id, item.question.answers.first().pk)
            services.finish_exam(practice)
        exam = services.start_exam(self.user)
        for item in exam.items.select_related("question"):
            services.save_answer(exam, item.question_id, item.question.answers.last().pk)
        services.finish_exam(exam)
        return exam, services.start_practice(self.user, Topic.objects.first()), services

    def _counts(self, exam, practice, open_exam):
        from django.db import connection
        from django.test.utils import CaptureQueriesContext

        urls = {
            "topics": reverse("topic_list"),
            "profile": reverse("profile"),
            "result": reverse("result", args=[exam.pk]),
            "practice": reverse("practice", args=[practice.pk]),
            "exam": reverse("exam", args=[open_exam.pk]),
            "home": reverse("home"),
            "themes": reverse("theme_list"),
        }
        counts = {}
        for name, url in urls.items():
            with CaptureQueriesContext(connection) as ctx:
                self.assertEqual(self.client.get(url).status_code, 200, name)
            counts[name] = len(ctx)
        return counts

    def test_query_count_does_not_grow_with_data(self):
        exam, practice, services = self._grow(topics=2, per_topic=12)
        open_exam = services.start_exam(self.user)
        small = self._counts(exam, practice, open_exam)
        services.finish_exam(open_exam)

        exam, practice, services = self._grow(topics=4, per_topic=15)
        open_exam = services.start_exam(self.user)
        large = self._counts(exam, practice, open_exam)
        self.assertEqual(small, large)
        # Umumiy chegara (home: dashboard + keyingi bilet + so'nggi APK + saqlanganlar soni = 14)
        self.assertTrue(all(n <= 14 for n in large.values()), large)


class QuestionAdminNavigationTests(TestCase):
    def setUp(self):
        from results.tests import make_questions

        self.client.force_login(User.objects.create_user("boss", "boss@example.com", "parol12345", role="admin"))
        self.t1 = Topic.objects.create(name="1-bilet", slug="bilet-1", order=1)
        self.t2 = Topic.objects.create(name="2-bilet", slug="bilet-2", order=2)
        make_questions(self.t1, 2)
        make_questions(self.t2, 2, start=100)
        self.q = list(Question.objects.order_by("topic__order", "id"))

    def change_url(self, q):
        return reverse("admin:quiz_question_change", args=[q.pk])

    def test_prev_next_links_cross_ticket_boundary(self):
        resp = self.client.get(self.change_url(self.q[1]))  # 1-biletning oxirgi savoli
        self.assertContains(resp, "2 / 2-savol")
        self.assertContains(resp, f'href="{self.change_url(self.q[0])}"')
        self.assertContains(resp, f'href="{self.change_url(self.q[2])}"')  # 2-biletning birinchisi

    def test_save_and_next_redirects_to_next_question(self):
        q = self.q[0]
        answers = list(q.answers.all())
        data = {
            "topic": q.topic_id, "text": q.text, "explanation": "Yangi izoh", "is_active": "on", "_savenext": "1",
            "answers-TOTAL_FORMS": str(len(answers)), "answers-INITIAL_FORMS": str(len(answers)),
            "answers-MIN_NUM_FORMS": "0", "answers-MAX_NUM_FORMS": "4",
        }
        for i, a in enumerate(answers):
            data[f"answers-{i}-id"] = a.pk
            data[f"answers-{i}-question"] = q.pk
            data[f"answers-{i}-text"] = a.text
            if a.is_correct:
                data[f"answers-{i}-is_correct"] = "on"
        resp = self.client.post(self.change_url(q), data)
        self.assertRedirects(resp, self.change_url(self.q[1]), fetch_redirect_response=False)
        q.refresh_from_db()
        self.assertEqual(q.explanation, "Yangi izoh")

    def test_search_by_ticket_name(self):
        resp = self.client.get(reverse("admin:quiz_question_changelist"), {"q": "2-bilet"})
        self.assertEqual(resp.context["cl"].result_count, 2)


class AdminPagesTests(TestCase):
    """Admin (unfold): sahifalar ochiladi, so'rovlar soni ma'lumotga bog'liq emas."""

    def setUp(self):
        self.admin = User.objects.create_user("boss", "boss@example.com", "parol12345", role="admin")
        self.client.force_login(self.admin)

    def _fill(self, n_topics, per_topic):
        from results import services
        from results.tests import make_questions

        start = Topic.objects.count()
        student = User.objects.create_user(f"s{start}", f"s{start}@example.com", "Kuchli-parol-2026")
        for i in range(start, start + n_topics):
            topic = Topic.objects.create(name=f"Mavzu {i}", slug=f"mavzu-{i}", order=i)
            make_questions(topic, per_topic, start=i * 100)
        exam = services.start_exam(student)
        for item in exam.items.select_related("question"):
            services.save_answer(exam, item.question_id, item.question.answers.last().pk)
        return services.finish_exam(exam)

    def _count(self, url):
        from django.db import connection
        from django.test.utils import CaptureQueriesContext

        with CaptureQueriesContext(connection) as ctx:
            resp = self.client.get(url)
        self.assertEqual(resp.status_code, 200, url)
        return len(ctx)

    def _retake(self, times):
        """Yana `times` ta o'quvchi barcha savollarga xato javob beradi (har savolga +times javob)."""
        from results import services

        for i in range(times):
            student = User.objects.create_user(f"r{i}", f"r{i}@example.com", "Kuchli-parol-2026")
            exam = services.start_exam(student)
            for item in exam.items.select_related("question"):
                services.save_answer(exam, item.question_id, item.question.answers.last().pk)
            services.finish_exam(exam)

    def test_dashboard_shows_real_data(self):
        self._fill(1, 20)
        # bitta javobdan "100% xato" deyilmaydi
        self.assertEqual(self.client.get(reverse("admin:index")).context["dash"]["hardest"], [])
        self._retake(2)
        resp = self.client.get(reverse("admin:index"))
        dash = resp.context["dash"]
        self.assertEqual(dash["kpi"]["questions"]["total"], 20)
        self.assertEqual(dash["kpi"]["exams"]["finished"], 3)
        self.assertEqual(dash["chart"]["total"], 3)
        self.assertEqual(len(dash["hardest"]), 5)
        self.assertContains(resp, "Kontent holati")

    def test_query_counts_do_not_grow(self):
        exam = self._fill(2, 12)
        urls = lambda e: [
            reverse("admin:index"),
            reverse("admin:quiz_question_changelist"),
            reverse("admin:quiz_question_changelist") + "?izoh=yoq",
            reverse("admin:results_exam_changelist"),
            reverse("admin:results_exam_change", args=[e.pk]),
            reverse("admin:accounts_user_changelist"),
            reverse("admin:quiz_topic_changelist"),
        ]
        [self._count(u) for u in urls(exam)]  # keshlarni isitish (ContentType va h.k.)
        small = [self._count(u) for u in urls(exam)]
        exam = self._fill(4, 15)
        large = [self._count(u) for u in urls(exam)]
        self.assertEqual(small, large)

    def test_question_change_form_with_stats(self):
        exam = self._fill(1, 20)
        question = exam.items.first().question
        resp = self.client.get(reverse("admin:quiz_question_change", args=[question.pk]))
        self.assertContains(resp, "Savol statistikasi")
        self.assertContains(resp, "1 marta")

    def test_bulk_deactivate(self):
        self._fill(1, 3)
        ids = list(Question.objects.values_list("pk", flat=True))
        self.client.post(reverse("admin:quiz_question_changelist"), {"action": "deactivate", "_selected_action": ids})
        self.assertFalse(Question.objects.filter(is_active=True).exists())

    def test_hard_filter_and_list_head(self):
        exam = self._fill(1, 20)  # oxirgi javob tanlangan — hammasi xato
        self._retake(2)  # qiyinlik kamida 3 ta javobdan keyin
        resp = self.client.get(reverse("admin:quiz_question_changelist") + "?qiyin=ha")
        self.assertEqual(resp.context["cl"].result_count, exam.total_questions)
        self.assertContains(resp, "Qiyin savollar (&gt;50% xato)")
        self.assertContains(resp, "Filtrlarni tozalash")

    def test_exam_change_shows_mistake_analysis(self):
        exam = self._fill(1, 20)
        resp = self.client.get(reverse("admin:results_exam_change", args=[exam.pk]))
        self.assertEqual(resp.context["prava_counts"]["bad"], exam.total_questions - exam.score)
        self.assertContains(resp, "Toʻgʻri javob:")

    def test_user_list_head_counts(self):
        self._fill(1, 20)
        resp = self.client.get(reverse("admin:accounts_user_changelist") + "?role__exact=admin")
        self.assertEqual(resp.context["cl"].result_count, 1)
        self.assertContains(resp, "Adminlar (1)")

    def test_exam_admin_is_read_only(self):
        exam = self._fill(1, 3)
        resp = self.client.post(reverse("admin:results_exam_delete", args=[exam.pk]), {"post": "yes"})
        self.assertEqual(resp.status_code, 403)


class SourceMatchTests(TestCase):
    """quiz.source_match: bazadagi savol → Excel qatori (matn + javoblar to'plami)."""

    def _index(self, rows):
        from types import SimpleNamespace

        from .source_match import SourceIndex

        idx = SourceIndex.__new__(SourceIndex)
        idx.rows = [SimpleNamespace(number=i, ticket=t, position=p, text=text, answers=ans, correct=0,
                                    correct_text=ans[0], image_name=img, note="")
                    for i, (t, p, text, ans, img) in enumerate(rows, start=2)]
        from collections import defaultdict

        from .source_match import norm
        idx.by_text = defaultdict(list)
        for r in idx.rows:
            idx.by_text[norm(r.text)].append(r)
        idx.used = set()
        return idx

    def test_normalizes_spaces_case_and_apostrophes(self):
        idx = self._index([(1, 1, "Toʻxtash   taʼqiqlanadimi?", ["Ha.", "Yoʻq."], "")])
        q = Question(text="to'xtash ta`qiqlanadimi?")
        m = idx.match(q, ["YO‘Q.", "ha."])
        self.assertEqual(m.status, "mos")
        self.assertEqual((m.row.ticket, m.row.position), (1, 1))

    def test_same_text_different_answers_is_not_a_match(self):
        idx = self._index([(1, 1, "Qayrilish taqiqlanadi:", ["A", "B"], "")])
        m = idx.match(Question(text="Qayrilish taqiqlanadi:"), ["A", "C"])
        self.assertIsNone(m.row)
        self.assertEqual(m.status, "javoblar farq")

    def test_identical_rows_are_distributed_and_image_name_wins(self):
        idx = self._index([(1, 1, "Savol", ["A", "B"], "b001_s01_0.jpeg"),
                           (9, 4, "Savol", ["A", "B"], "b009_s04_0.jpeg")])
        first = idx.match(Question(text="Savol"), ["A", "B"], "b009_s04_0.jpeg")
        second = idx.match(Question(text="Savol"), ["A", "B"])
        self.assertEqual(first.row.image_name, "b009_s04_0.jpeg")
        self.assertEqual(second.row.image_name, "b001_s01_0.jpeg")  # ishlatilmagan qator olinadi


class AppDownloadTests(TestCase):
    """Bosh sahifadagi "Android ilovani yuklab olish" va /ilova/ doimiy havolasi."""

    def setUp(self):
        import tempfile

        from django.core.files.base import ContentFile

        from api.models import AppRelease

        self.media = tempfile.TemporaryDirectory()
        self.addCleanup(self.media.cleanup)
        override = self.settings(MEDIA_ROOT=self.media.name)
        override.enable()
        self.addCleanup(override.disable)
        self.AppRelease = AppRelease
        self.ContentFile = ContentFile

    def _release(self, code, name):
        r = self.AppRelease(version_code=code, version_name=name)
        r.apk.save(f"prava-{name}.apk", self.ContentFile(b"x" * 2048), save=False)
        r.save()
        return r

    def test_no_release_hides_button_and_404(self):
        self.assertNotContains(self.client.get(reverse("home")), reverse("app_download"))
        self.assertEqual(self.client.get(reverse("app_download")).status_code, 404)

    def test_button_and_redirect_to_latest(self):
        self._release(1, "0.1.0")
        latest = self._release(2, "0.2.0")
        resp = self.client.get(reverse("home"))
        self.assertContains(resp, reverse("app_download"))
        self.assertContains(resp, "v0.2.0")
        self.assertRedirects(self.client.get(reverse("app_download")), latest.apk.url, fetch_redirect_response=False)

    def test_missing_file_does_not_break_home(self):
        r = self._release(1, "0.1.0")
        r.apk.storage.delete(r.apk.name)
        resp = self.client.get(reverse("home"))
        self.assertEqual(resp.status_code, 200)
        self.assertNotContains(resp, reverse("app_download"))


class UseUpscaledImagesTests(TestCase):
    """use_upscaled_images: _asl -> _2x almashtirish, --exclude, yaroqsiz nusxa, --revert."""

    def setUp(self):
        import tempfile
        from pathlib import Path

        from PIL import Image

        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        root = Path(self.tmp.name)
        self.media, self.up = root / "media", root / "up"
        (self.media / "questions").mkdir(parents=True)
        self.up.mkdir()
        topic = Topic.objects.create(name="T", slug="t")
        self.q = {}
        for n in ("b1", "b2", "b3"):
            Image.new("RGB", (10, 8)).save(self.media / f"questions/{n}_asl.jpeg")
            Image.new("RGB", (20, 16)).save(self.up / f"{n}_2x.jpg")
            self.q[n] = Question.objects.create(topic=topic, text=n, image=f"questions/{n}_asl.jpeg")
        override = self.settings(MEDIA_ROOT=str(self.media))
        override.enable()
        self.addCleanup(override.disable)

    def run_cmd(self, *args):
        from django.core.management import call_command

        out = io.StringIO()
        call_command("use_upscaled_images", "--dir", str(self.up), *args, stdout=out)
        return out.getvalue()

    def images(self):
        return {n: Question.objects.get(pk=q.pk).image.name for n, q in self.q.items()}

    def test_dry_run_changes_nothing(self):
        self.assertIn("Almashtiriladi: 3", self.run_cmd())
        self.assertEqual(self.images()["b1"], "questions/b1_asl.jpeg")
        self.assertFalse((self.media / "questions/b1_2x.jpg").exists())

    def test_apply_exclude_and_revert(self):
        self.run_cmd("--apply", "--exclude", "b2")
        self.assertEqual(self.images(), {"b1": "questions/b1_2x.jpg", "b2": "questions/b2_asl.jpeg", "b3": "questions/b3_2x.jpg"})
        self.assertTrue((self.media / "questions/b1_2x.jpg").is_file())
        self.assertTrue((self.media / "questions/b1_asl.jpeg").is_file())  # asli o'chirilmaydi
        self.run_cmd("--revert", "--apply")
        self.assertEqual(set(self.images().values()), {f"questions/{n}_asl.jpeg" for n in self.q})

    def test_wrong_size_copy_blocks_apply(self):
        from django.core.management.base import CommandError
        from PIL import Image

        Image.new("RGB", (30, 16)).save(self.up / "b3_2x.jpg")
        with self.assertRaises(CommandError):
            self.run_cmd("--apply")
        self.assertEqual(self.images()["b1"], "questions/b1_asl.jpeg")  # hech narsa yozilmadi


class ShuffledAnswersTests(TestCase):
    def _answers(self, *texts):
        return [Answer(pk=i, text=t) for i, t in enumerate(texts, start=1)]

    def test_order_is_stable_per_seed_and_varies_between_sessions(self):
        answers = self._answers("Qizil", "Yashil", "Sariq", "Koʻk")
        first = [a.pk for a in shuffled_answers(answers, "1:7")]
        self.assertEqual(first, [a.pk for a in shuffled_answers(answers, "1:7")])
        self.assertEqual(sorted(first), [1, 2, 3, 4])
        orders = {tuple(a.pk for a in shuffled_answers(answers, f"{i}:7")) for i in range(30)}
        self.assertGreater(len(orders), 5)

    def test_answers_referring_to_other_options_keep_order(self):
        for text in ("1 va 2.", "3 va 5", "C va B javoblar toʻgʻri.", "Yuqoridagi barcha holatlar.",
                     "Sanab oʻtilgan hollarda.", "Hammasi."):
            answers = self._answers("Bir", "Ikki", "Uch", text)
            for i in range(10):
                self.assertEqual(shuffled_answers(answers, i), answers, text)

    def test_measurements_are_shuffled(self):
        answers = self._answers("0,8 mm.", "1,2 mm.", "1,6 mm.", "2,0 mm.")
        self.assertTrue(any(shuffled_answers(answers, i) != answers for i in range(10)))


class LibraryTests(TestCase):
    """Saqlanganlar, qidiruv va xato haqida xabar (sayt)."""

    def setUp(self):
        from results.tests import make_questions

        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.other = User.objects.create_user("vali", "vali@example.com", "Kuchli-parol-2026")
        self.client.force_login(self.user)
        self.topic = Topic.objects.create(name="1-bilet", slug="bilet-1", order=1)
        self.questions = make_questions(self.topic, 22)
        self.q = self.questions[0]
        self.q.text = "Quvib oʻtish qayerda taqiqlanadi?"
        self.q.save()

    def _post(self, name, data, pk=None):
        return self.client.post(reverse(name, args=[pk or self.q.pk]), data, content_type="application/json")

    def test_pages_require_login(self):
        self.client.logout()
        for name in ("saved_list", "question_search"):
            self.assertEqual(self.client.get(reverse(name)).status_code, 302)
        self.assertEqual(self._post("question_save", {"saved": True}).status_code, 302)

    def test_save_is_idempotent_private_and_removable(self):
        for _ in range(2):
            self.assertTrue(self._post("question_save", {"saved": True}).json()["is_saved"])
        self.assertEqual(SavedQuestion.objects.filter(user=self.user).count(), 1)
        self.assertContains(self.client.get(reverse("saved_list")), "Quvib oʻtish")
        self.client.force_login(self.other)
        self.assertNotContains(self.client.get(reverse("saved_list")), "Quvib oʻtish")
        self._post("question_save", {"saved": False})
        self.assertEqual(SavedQuestion.objects.filter(user=self.user).count(), 1)  # begonaniki o'chmaydi
        self.client.force_login(self.user)
        self._post("question_save", {"saved": False})
        self.assertFalse(SavedQuestion.objects.exists())

    def test_save_rejects_bad_body_and_unknown_question(self):
        self.assertEqual(self._post("question_save", {"saved": "ha"}).status_code, 400)
        self.assertEqual(self._post("question_save", [1]).status_code, 400)
        self.assertEqual(self._post("question_save", {"saved": True}, pk=999999).status_code, 404)

    def test_practice_from_saved(self):
        from results.models import Exam

        self.assertRedirects(self.client.post(reverse("saved_start")), reverse("saved_list"))
        self._post("question_save", {"saved": True})
        self.client.post(reverse("saved_start"))
        exam = Exam.objects.get(mode=Exam.MODE_SAVED)
        page = self.client.get(reverse("practice", args=[exam.pk]))
        self.assertContains(page, "Saqlangan savollar")
        self.assertContains(page, 'class="q-action is-on"', count=1)
        self.client.post(reverse("exam_finish", args=[exam.pk]))
        self.assertContains(self.client.get(reverse("result", args=[exam.pk])), "Saqlangan savollar")

    def test_search_ignores_apostrophes_and_finds_answers_and_id(self):
        for query in ("o\'tish quvib", "oʻtish", "OTISH", "o’tish", str(self.q.pk), f"#{self.q.pk}"):
            resp = self.client.get(reverse("question_search"), {"q": query})
            self.assertEqual(resp.context["questions"][0].pk, self.q.pk, query)
        found, total = library.search(self.user, "Javob 21-3")
        self.assertEqual([q.pk for q in found], [self.questions[21].pk])
        self.assertEqual(library.search(self.user, "a"), ([], 0))
        self.assertEqual(library.search(self.user, "  '  "), ([], 0))
        self.assertContains(self.client.get(reverse("question_search"), {"q": "zzz"}), "Hech narsa topilmadi")

    def test_search_skips_inactive(self):
        Question.objects.filter(pk=self.q.pk).update(is_active=False)
        self.assertEqual(library.search(self.user, "quvib")[1], 0)

    def test_correct_answer_hidden_while_exam_is_open(self):
        from results import services

        url = reverse("question_search") + "?q=quvib"
        self.assertContains(self.client.get(url), 'class="is-correct"', count=1)
        exam = services.start_exam(self.user)
        page = self.client.get(url)
        self.assertNotContains(page, "is-correct")
        self.assertNotContains(page, self.q.explanation)
        self.assertContains(page, "Imtihon ketmoqda")
        services.finish_exam(exam)
        self.assertContains(self.client.get(url), 'class="is-correct"')

    def test_report_validation_and_single_open_report(self):
        self.assertEqual(self._post("question_report", {"reason": "xxx"}).status_code, 400)
        self.assertEqual(self._post("question_report", {"reason": None}).status_code, 400)
        self.assertEqual(self._post("question_report", {"reason": "other", "comment": " "}).status_code, 400)
        self.assertTrue(self._post("question_report", {"reason": "image"}).json()["ok"])
        self._post("question_report", {"reason": "text", "comment": "x" * 900})
        report = QuestionReport.objects.get()
        self.assertEqual((report.reason, len(report.comment)), ("text", 500))
        QuestionReport.objects.update(is_resolved=True)
        self._post("question_report", {"reason": "answer"})
        self.assertEqual(QuestionReport.objects.count(), 2)

    def test_report_admin(self):
        library.report(self.user, self.q, "answer", "Kalit xato")
        admin = User.objects.create_user("boss", "boss@example.com", "Kuchli-parol-2026", role="admin")
        self.client.force_login(admin)
        url = reverse("admin:quiz_questionreport_changelist")
        self.assertContains(self.client.get(url), "Kalit xato")
        report = QuestionReport.objects.get()
        self.assertEqual(self.client.get(reverse("admin:quiz_questionreport_change", args=[report.pk])).status_code, 200)
        self.client.post(url, {"action": "resolve", "_selected_action": [report.pk]})
        report.refresh_from_db()
        self.assertTrue(report.is_resolved)


class ThemeTests(TestCase):
    """Mavzular: ro'yxat, mashq, foiz va biriktirish komandasi."""

    def setUp(self):
        from results.tests import make_questions

        self.user = User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026")
        self.client.force_login(self.user)
        self.topic = Topic.objects.create(name="1-bilet", slug="bilet-1", order=1)
        self.signs = Theme.objects.create(name="Yoʻl belgilari", slug="belgilar", order=1)
        self.empty = Theme.objects.create(name="Boʻsh mavzu", slug="bosh", order=2)
        self.questions = make_questions(self.topic, 30)
        Question.objects.filter(pk__in=[q.pk for q in self.questions[:25]]).update(theme=self.signs)

    def _solve(self, exam):
        from results import services

        for item in exam.items.select_related("question"):
            services.save_answer(exam, item.question_id, item.question.answers.get(is_correct=True).pk)
        return services.finish_exam(exam)

    def test_list_hides_empty_themes_and_requires_login(self):
        page = self.client.get(reverse("theme_list"))
        self.assertContains(page, "Yoʻl belgilari")
        self.assertContains(page, "0 / 25 savol")
        self.assertNotContains(page, "Boʻsh mavzu")
        self.client.logout()
        self.assertEqual(self.client.get(reverse("theme_list")).status_code, 302)

    def test_practice_flow_and_result(self):
        from results.models import Exam

        self.client.post(reverse("theme_start", args=["belgilar"]))
        exam = Exam.objects.get()
        self.assertEqual((exam.mode, exam.theme, exam.total_questions), (Exam.MODE_THEME, self.signs, 20))
        self.assertFalse(exam.items.exclude(question__theme=self.signs).exists())
        self.assertContains(self.client.get(reverse("practice", args=[exam.pk])), "Yoʻl belgilari")
        self._solve(exam)
        self.assertContains(self.client.get(reverse("result", args=[exam.pk])), "Shu mavzudan yana mashq")
        self.assertContains(self.client.get(reverse("theme_list")), "20 / 25 savol")
        self.assertContains(self.client.get(reverse("profile")), "Yoʻl belgilari")

    def test_unsolved_questions_come_first(self):
        from results import services

        first = self._solve(services.start_theme(self.user, self.signs))
        done = set(first.items.values_list("question_id", flat=True))
        second = services.start_theme(self.user, self.signs)
        ids = set(second.items.values_list("question_id", flat=True))
        self.assertEqual(len(ids - done), 5)  # qolgan 5 ta yangi savolning hammasi chiqdi
        self.assertEqual(len(ids), 20)

    def test_empty_or_unknown_theme(self):
        self.assertRedirects(self.client.post(reverse("theme_start", args=["bosh"])), reverse("theme_list"))
        self.assertEqual(self.client.post(reverse("theme_start", args=["yoq"])).status_code, 404)
        self.assertEqual(self.client.get(reverse("theme_start", args=["belgilar"])).status_code, 405)

    def test_assign_command_keeps_manual_changes(self):
        import json
        import tempfile
        from pathlib import Path
        from unittest.mock import patch

        from django.core.management import call_command

        q1, q2, q3 = self.questions[:3]
        Question.objects.update(theme=None)
        Question.objects.filter(pk=q2.pk).update(theme=self.empty)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "m.json"
            keys = [theme_key(q.text, q.image) for q in (q1, q2)]
            path.write_text(json.dumps({"themes": [{"slug": "belgilar", "name": "X", "questions": keys}]}), encoding="utf-8")
            with patch("quiz.management.commands.assign_themes.DATA_FILE", path):
                out = io.StringIO()
                call_command("assign_themes", stdout=out)
                themes = [Question.objects.get(pk=q.pk).theme for q in (q1, q2, q3)]
                self.assertEqual(themes, [self.signs, self.empty, None])
                self.assertIn("Mavzusiz faol savollar: 28", out.getvalue())
                call_command("assign_themes", force=True, stdout=out)
                self.assertEqual(Question.objects.get(pk=q2.pk).theme, self.signs)

    def test_data_file_is_consistent(self):
        import json

        from quiz.management.commands.assign_themes import DATA_FILE

        themes = json.loads(DATA_FILE.read_text(encoding="utf-8"))["themes"]
        keys = [k for t in themes for k in t["questions"]]
        self.assertEqual(len(themes), 16)
        self.assertEqual(len(keys), len(set(keys)))  # savol faqat bitta mavzuda

    def test_admin_pages(self):
        admin = User.objects.create_user("boss", "boss@example.com", "Kuchli-parol-2026", role="admin")
        self.client.force_login(admin)
        self.assertContains(self.client.get(reverse("admin:quiz_theme_changelist")), "25 ta faol")
        self.assertEqual(self.client.get(reverse("admin:quiz_theme_change", args=[self.signs.pk])).status_code, 200)
        url = reverse("admin:quiz_question_changelist") + f"?theme__id__exact={self.signs.pk}"
        self.assertEqual(self.client.get(url).context["cl"].result_count, 25)


class SignReferenceTests(TestCase):
    """Yo'l belgilari ma'lumotnomasi: ma'lumot fayli, rasmlar, sahifalar."""

    def test_data_is_complete(self):
        from django.contrib.staticfiles import finders

        from . import signs

        groups = signs.groups()
        self.assertEqual(len(groups), 7)
        images = [i for g in groups for s in g["signs"] for i in s["images"]]
        self.assertEqual([i["file"] for i in images if not finders.find(f"img/signs/{i['file']}")], [])
        self.assertEqual(len(images), len({i["file"] for i in images}))
        self.assertEqual(len(signs.credits()), len(images))
        for credit in signs.credits():  # muallif va litsenziya — CC BY-SA talabi
            self.assertTrue(credit["author"] and credit["license"], credit)
        codes = [s["code"] for g in groups for s in g["signs"]]
        self.assertEqual(len(codes), len(set(codes)))
        self.assertFalse([s["code"] for g in groups for s in g["signs"] if not (s["name"] and s["text"])])

    def test_page_is_public_and_practice_needs_login(self):
        from results.tests import make_questions

        page = self.client.get(reverse("sign_list"))
        self.assertContains(page, "Toʻxtash taqiqlangan")
        self.assertNotContains(page, "Belgilar boʻyicha mashq")  # mavzuda savol yo'q
        theme = Theme.objects.create(name="Yoʻl belgilari", slug="belgilar")
        make_questions(Topic.objects.create(name="1-bilet", slug="bilet-1"), 3)
        Question.objects.update(theme=theme)
        self.assertContains(self.client.get(reverse("sign_list")), "?next=")
        self.client.force_login(User.objects.create_user("ali", "ali@example.com", "Kuchli-parol-2026"))
        self.assertContains(self.client.get(reverse("sign_list")), reverse("theme_start", args=["belgilar"]))
        self.assertContains(self.client.get(reverse("sign_credits")), "CC BY-SA")
