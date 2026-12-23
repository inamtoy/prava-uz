from django.urls import path

from . import views

urlpatterns = [
    path("", views.home, name="home"),
    path("ilova/", views.app_download, name="app_download"),
    path("mavzular/", views.topic_list, name="topic_list"),
    path("mavzular/bolimlar/", views.theme_list, name="theme_list"),
    path("mavzular/bolimlar/<slug:slug>/mashq/", views.theme_start, name="theme_start"),
    path("belgilar/", views.sign_list, name="sign_list"),
    path("belgilar/manba/", views.sign_credits, name="sign_credits"),
    path("mashq/sessiya/<int:pk>/", views.practice, name="practice"),
    path("mashq/<slug:slug>/", views.practice_start, name="practice_start"),
    path("xatolarim/", views.mistakes_start, name="mistakes_start"),
    path("saqlanganlar/", views.saved_list, name="saved_list"),
    path("saqlanganlar/mashq/", views.saved_start, name="saved_start"),
    path("qidiruv/", views.question_search, name="question_search"),
    path("api/savol/<int:pk>/saqlash/", views.question_save, name="question_save"),
    path("api/savol/<int:pk>/xabar/", views.question_report, name="question_report"),
    path("maqsad/", views.set_daily_goal, name="set_daily_goal"),
    path("imtihon/", views.exam_start, name="exam_start"),
    path("imtihon/<int:pk>/", views.exam, name="exam"),
    path("imtihon/<int:pk>/yakunlash/", views.exam_finish, name="exam_finish"),
    path("api/imtihon/<int:pk>/javob/", views.exam_answer, name="exam_answer"),
]
