// 360px telefon ekranida asosiy ekranlar buzilmasdan (overflow'siz) chiziladi — yorug' va qorong'i rejimda.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/auth.dart';
import 'package:prava_uz/screens/home.dart';
import 'package:prava_uz/screens/leaderboard.dart';
import 'package:prava_uz/screens/profile_edit.dart';
import 'package:prava_uz/screens/quiz.dart';
import 'package:prava_uz/screens/result.dart';
import 'package:prava_uz/screens/saved.dart';
import 'package:prava_uz/screens/search.dart';
import 'package:prava_uz/screens/settings.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:prava_uz/screens/signs.dart';
import 'package:prava_uz/screens/themes.dart';
import 'package:prava_uz/screens/topics.dart';
import 'package:prava_uz/screens/exam_start.dart';
import 'package:prava_uz/screens/profile.dart';

import '../test_screens/fixtures.dart';
import '../test_screens/shots.dart' show fakeServer;

Map<String, dynamic> _item(int n, {bool answered = false, bool correct = false}) => {
      'question_id': n,
      'order': n,
      'text': 'Chorrahada qaysi transport vositasi birinchi boʻlib harakatlanishi kerak? Savol $n',
      'image': null,
      'answers': [
        for (var a = 1; a <= 4; a++) {'id': n * 10 + a, 'text': 'Javob varianti $a — biroz uzunroq matn bilan'},
      ],
      'answered': answered,
      if (answered) ...{
        'is_correct': correct,
        'selected_answer_id': n * 10 + 2,
        'correct_answer_id': correct ? n * 10 + 2 : n * 10 + 1,
        'explanation': 'Izoh: oʻng tomondan yaqinlashayotgan transportga yoʻl beriladi.',
      },
    };

Map<String, dynamic> _home({bool fresh = false, bool allDone = false}) => {
      'daily': {
        'goal': 20,
        'today': fresh ? 0 : 12,
        'percent': fresh ? 0 : 60,
        'reached': false,
        'left': fresh ? 20 : 8,
        'streak': fresh ? 0 : 12,
        'week': const [],
        'calendar_week': [
          for (var i = 0; i < 7; i++)
            {
              'date': '2026-12-${14 + i}',
              'label': ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'][i],
              'count': fresh ? 0 : 20,
              'reached': !fresh && i < 3,
              'is_today': i == 3,
              'is_future': i > 3,
            },
        ],
      },
      'goal_choices': [10, 20, 30, 50],
      'mistakes_count': fresh ? 0 : 127,
      'current': fresh
          ? null
          : {'id': 9, 'mode': 'exam', 'topic': null, 'answered_count': 14, 'total_questions': 20, 'time_left': 754},
      'overall': {'percent': fresh ? 0 : 64, 'solved': fresh ? 0 : 864, 'total': 1350},
      'next_ticket': allDone
          ? null
          : {
              'slug': 'bilet-12', 'name': '12-bilet', 'number': fresh ? 1 : 12, 'question_count': 15,
              'session': fresh ? null : {'id': 4, 'answered_count': 6, 'total_questions': 15},
            },
      'tickets_solved': fresh ? 0 : 11,
      'tickets_total': 91,
      'saved_count': fresh ? 0 : 14,
      'exam_date': fresh ? null : '2027-01-31',
      'exam_days_left': fresh ? null : 39,
    };

const _result = {
  'mode': 'exam',
  'status': 'expired',
  'is_passed': false,
  'score': 15,
  'total_questions': 20,
  'percent': 75,
  'mistakes_count': 5,
  'elapsed_seconds': 1500,
  'topic': null,
  'mistakes': [
    {'order': 3, 'text': 'Savol matni', 'image': null, 'selected_answer': null, 'correct_answer': 'Toʻgʻri javob matni', 'explanation': 'Izoh'},
    {'order': 7, 'text': 'Savol matni', 'image': null, 'selected_answer': 'Notoʻgʻri', 'correct_answer': 'Toʻgʻri', 'explanation': ''},
  ],
};

final _leaders = {
  'week_start': '2026-11-23',
  'week_end': '2026-11-29',
  'top': [
    for (var i = 1; i <= 10; i++) {'rank': i, 'name': 'Foydalanuvchi ismi juda uzun $i', 'correct': 400 - i * 10, 'is_me': i == 4},
  ],
  'me': {'rank': 4, 'correct': 360},
  'my_correct': 360,
  'hidden': false,
  'participants': 1234,
  'to_top': 0,
};

Widget _dash(Map<String, dynamic> data, String name) => Scaffold(
      body: HomeDashboard(data: data, userName: name, onTicket: (_) {}, onResume: (_) {}, onMistakes: () {}, onOpenTab: (_) {}, onDrive: () {}, onSaved: () {}, onSearch: () {}, onExamDate: () {}, onSigns: () {}),
    );

/// Ma'lumotni serverdan oladigan ekranlar uchun soxta server javoblari (ekran nomi → yo'l → JSON).
final _routes = <String, Map<String, Object?>>{
  'saved': {'/saved/': questionList()},
  'saved-empty': {'/saved/': {'total': 0, 'answers_hidden': false, 'results': []}},
  'topics': {'/topics/': topicsList()},
  'themes': {'/themes/': themesList()},
  'signs': {'/signs/': signsData()},
  'profile': {'/stats/': profileStats()},
  'exam-start': {'/config/': examConfig, '/exams/': {'current': {'id': 5, 'started_at': '2026-12-15T09:40:00Z'}}},
};

Future<void> _pump(WidgetTester tester, Widget home, {required bool dark, double textScale = 1, Map<String, Object?> routes = const {}}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = buildTheme(dark: dark);
  await http.runWithClient(
    () => tester.pumpWidget(MaterialApp(
      theme: theme,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    )),
    () => fakeServer(routes),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
  });
  tearDown(() => buildTheme());

  final screens = <String, Widget Function()>{
    'login': () => const LoginScreen(),
    'register': () => const RegisterScreen(),
    'home-active': () => _dash(_home(), 'Abdurahmon Abdulazizov'),
    'home-new': () => _dash(_home(fresh: true), 'Ali'),
    'home-all-done': () => _dash(_home(allDone: true), 'Ali'),
    'profile-edit': () => const ProfileEditScreen(),
    'quiz-exam': () => QuizScreen(session: {
          'id': 1,
          'mode': 'exam',
          'time_left': 59,
          'items': [for (var i = 1; i <= 20; i++) _item(i, answered: i < 3, correct: i == 1)],
        }),
    'quiz-practice': () => QuizScreen(session: {
          'id': 2,
          'mode': 'practice',
          'time_left': null,
          'items': [_item(1, answered: true, correct: false), _item(2)],
        }),
    'result': () => const ResultScreen(result: _result),
    'leaderboard': () => Scaffold(body: LeaderboardView(data: _leaders, onSettings: () {})),
    'settings': () => const SettingsScreen(),
    'saved': () => const SavedScreen(),
    'saved-empty': () => const SavedScreen(),
    'search': () => const SearchScreen(),
    'topics': () => const TopicsScreen(),
    'themes': () => const Scaffold(body: ThemesTab()),
    'signs': () => const SignsScreen(),
    'sign-credits': () => SignCreditsScreen(credits: List<Map>.from(signsData()['credits'] as List)),
    'exam-start': () => const ExamStartScreen(),
    'profile': () => const ProfileScreen(),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      testWidgets('360px ${dark ? 'dark' : 'light'}: ${e.key}', (tester) async {
        await _pump(tester, e.value(), dark: dark, routes: _routes[e.key] ?? const {});
        expect(tester.takeException(), isNull);
      });
    }
  }

  // Katta shrift sozlamasi: yangi dizayndagi ekranlar 360px'da 1.3× va 2× shriftda ham overflow'siz
  const bigText = ['signs', 'themes', 'saved', 'saved-empty', 'search', 'home-active', 'home-new', 'home-all-done', 'settings', 'profile-edit', 'quiz-exam', 'quiz-practice', 'result', 'topics', 'exam-start', 'leaderboard', 'profile', 'login', 'register'];
  for (final scale in [1.3, 2.0]) {
    for (final key in bigText) {
      testWidgets('360px shrift ${scale}x: $key', (tester) async {
        await _pump(tester, screens[key]!(), dark: false, textScale: scale, routes: _routes[key] ?? const {});
        expect(tester.takeException(), isNull);
      });
    }
  }
}
