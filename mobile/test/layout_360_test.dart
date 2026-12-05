// 360px telefon ekranida asosiy ekranlar buzilmasdan (overflow'siz) chiziladi — yorug' va qorong'i rejimda.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:prava_uz/screens/auth.dart';
import 'package:prava_uz/screens/home.dart';
import 'package:prava_uz/screens/leaderboard.dart';
import 'package:prava_uz/screens/quiz.dart';
import 'package:prava_uz/screens/result.dart';
import 'package:prava_uz/screens/settings.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Map<String, dynamic> _home({bool fresh = false}) => {
      'daily': {
        'goal': 20,
        'today': fresh ? 0 : 12,
        'percent': fresh ? 0 : 60,
        'reached': false,
        'left': fresh ? 20 : 8,
        'streak': fresh ? 0 : 12,
        'week': [
          for (var i = 0; i < 7; i++)
            {'date': '2026-11-${19 + i}', 'label': ['Ch', 'Pa', 'Ju', 'Sh', 'Ya', 'Du', 'Se'][i], 'count': fresh ? 0 : 20, 'reached': !fresh && i != 6, 'is_today': i == 6},
        ],
      },
      'goal_choices': [10, 20, 30, 50],
      'mistakes_count': fresh ? 0 : 127,
      'current': fresh
          ? null
          : {'id': 9, 'mode': 'exam', 'topic': null, 'answered_count': 14, 'total_questions': 20, 'time_left': 754},
      'overall': {'percent': fresh ? 0 : 64, 'solved': fresh ? 0 : 864, 'total': 1350},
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

Future<void> _pump(WidgetTester tester, Widget home, {required bool dark}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = buildTheme(dark: dark);
  await tester.pumpWidget(MaterialApp(theme: theme, home: home, debugShowCheckedModeBanner: false));
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
  });
  tearDown(() => buildTheme());

  final screens = <String, Widget Function()>{
    'login': () => const LoginScreen(),
    'register': () => const RegisterScreen(),
    'home-active': () => Scaffold(
          body: HomeDashboard(data: _home(), userName: 'Abdurahmon', onResume: (_) {}, onMistakes: () {}, onGoal: () {}, onOpenTab: (_) {}),
        ),
    'home-new': () => Scaffold(
          body: HomeDashboard(data: _home(fresh: true), userName: 'Ali', onResume: (_) {}, onMistakes: () {}, onGoal: () {}, onOpenTab: (_) {}),
        ),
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
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      testWidgets('360px ${dark ? 'dark' : 'light'}: ${e.key}', (tester) async {
        await _pump(tester, e.value(), dark: dark);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
