from django.urls import path

from . import views

urlpatterns = [
    path("auth/register/", views.register, name="api_register"),
    path("auth/login/", views.login, name="api_login"),
    path("auth/logout/", views.logout, name="api_logout"),
    path("me/", views.me, name="api_me"),
    path("me/goal/", views.daily_goal, name="api_daily_goal"),
    path("me/exam-date/", views.exam_date, name="api_exam_date"),
    path("me/password/", views.change_password, name="api_change_password"),
    path("leaderboard/", views.leaderboard, name="api_leaderboard"),
    path("home/", views.home, name="api_home"),
    path("mistakes/", views.mistakes_start, name="api_mistakes"),
    path("saved/", views.saved, name="api_saved"),
    path("questions/search/", views.question_search, name="api_question_search"),
    path("questions/<int:pk>/save/", views.question_save, name="api_question_save"),
    path("questions/<int:pk>/report/", views.question_report, name="api_question_report"),
    path("config/", views.config, name="api_config"),
    path("app/version/", views.app_version, name="api_app_version"),
    path("topics/", views.topics, name="api_topics"),
    path("topics/<slug:slug>/practice/", views.practice_start, name="api_practice_start"),
    path("signs/", views.sign_list, name="api_signs"),
    path("themes/", views.themes, name="api_themes"),
    path("themes/<slug:slug>/practice/", views.theme_start, name="api_theme_start"),
    path("exams/", views.exam_current_or_start, name="api_exams"),
    path("sessions/<int:pk>/", views.session, name="api_session"),
    path("sessions/<int:pk>/answer/", views.answer, name="api_answer"),
    path("sessions/<int:pk>/finish/", views.finish, name="api_finish"),
    path("sessions/<int:pk>/result/", views.result, name="api_result"),
    path("stats/", views.stats, name="api_stats"),
]
