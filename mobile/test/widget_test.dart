import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/auth.dart';
import 'package:prava_uz/screens/home.dart';
import 'package:prava_uz/screens/leaderboard.dart';
import 'package:prava_uz/screens/settings.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prava_uz/screens/quiz.dart';
import 'package:prava_uz/screens/result.dart';
import 'package:prava_uz/updater.dart';
import 'package:prava_uz/widgets/road_art.dart';
import 'package:prava_uz/widgets/update_dialog.dart';

Map<String, dynamic> _item(int n, {bool answered = false, bool correct = false}) => {
      'question_id': n,
      'order': n,
      'text': 'Savol $n',
      'image': null,
      'answers': [
        {'id': n * 10 + 1, 'text': 'Javob A$n'},
        {'id': n * 10 + 2, 'text': 'Javob B$n'},
      ],
      'answered': answered,
      if (answered) ...{
        'is_correct': correct,
        'selected_answer_id': n * 10 + 2,
        'correct_answer_id': n * 10 + 1,
        'explanation': 'Izoh $n',
      },
    };

Widget _app(Widget home) => MaterialApp(home: home);

void main() {

  testWidgets('Login ekrani bo\'sh formada xato ko\'rsatadi', (tester) async {
    await tester.pumpWidget(_app(const LoginScreen()));
    await tester.tap(find.text('Kirish'));
    await tester.pump();
    expect(find.text('Login va parolni kiriting.'), findsOneWidget);
  });

  testWidgets('Mashq: birinchi javobsiz savoldan boshlanadi, javob berilganida izoh ko\'rinadi', (tester) async {
    final session = {
      'id': 1,
      'mode': 'practice',
      'time_left': null,
      'items': [_item(1, answered: true, correct: false), _item(2)],
    };
    await tester.pumpWidget(_app(QuizScreen(session: session)));
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Savol 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Oldingi savol'));
    await tester.pump();
    expect(find.text('Savol 1'), findsOneWidget);
    expect(find.text('Notoʻgʻri'), findsOneWidget);
    expect(find.text('Izoh 1'), findsOneWidget);
  });

  testWidgets('Imtihon: taymer serverdagi qiymatdan boshlanadi', (tester) async {
    final session = {
      'id': 2,
      'mode': 'exam',
      'time_left': 299,
      'items': [_item(1), _item(2)],
    };
    await tester.pumpWidget(_app(QuizScreen(session: session)));
    expect(find.text('04:59'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:58'), findsOneWidget);
  });

  testWidgets('Natija: o\'tdi va xatolar tahlili', (tester) async {
    await tester.pumpWidget(_app(const ResultScreen(result: {
      'mode': 'exam',
      'status': 'finished',
      'is_passed': true,
      'score': 18,
      'total_questions': 20,
      'percent': 90,
      'elapsed_seconds': 600,
      'topic': null,
      'mistakes': [
        {'order': 3, 'text': 'Savol 3', 'image': null, 'selected_answer': null, 'correct_answer': 'A', 'explanation': ''},
      ],
    })));
    expect(find.text('Imtihondan oʻtdingiz'), findsOneWidget);
    expect(find.text('18 / 20'), findsOneWidget);
    expect(find.textContaining('Javob berilmagan', findRichText: true), findsOneWidget);
  });

  Map<String, dynamic> homeData({Map? ticket, Map? current, int mistakes = 0, int solved = 0}) => {
        'daily': {
          'goal': 20,
          'today': 12,
          'percent': 60,
          'reached': false,
          'left': 8,
          'streak': 1,
          'week': const [],
          'calendar_week': [
            for (var i = 0; i < 7; i++)
              {
                'date': '2026-12-${14 + i}',
                'label': ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'][i],
                'count': i == 0 ? 20 : (i == 1 ? 12 : 0),
                'reached': i == 0,
                'is_today': i == 1,
                'is_future': i > 1,
              },
          ],
        },
        'goal_choices': [10, 20, 30, 50],
        'mistakes_count': mistakes,
        'current': current,
        'overall': {'percent': 2, 'solved': 27, 'total': 1350},
        'next_ticket': ticket,
        'tickets_solved': solved,
        'tickets_total': 91,
      };

  Widget dash(Map<String, dynamic> data, {ValueChanged<Map>? onTicket, ValueChanged<Map>? onResume, VoidCallback? onMistakes, ValueChanged<int>? onTab}) =>
      _app(Scaffold(
        body: HomeDashboard(
          data: data,
          userName: 'Inomjon',
          onTicket: onTicket ?? (_) {},
          onResume: onResume ?? (_) {},
          onMistakes: onMistakes ?? () {},
          onOpenTab: onTab ?? (_) {},
        ),
      ));

  testWidgets('Bosh ekran: hero keyingi biletni boshlaydi, maqsad va tayyorgarlik haqiqiy maʼlumotdan', (tester) async {
    Map? started;
    var tab = -1;
    final ticket = {'slug': 'bilet-2', 'name': '2-bilet', 'number': 2, 'question_count': 13, 'session': null};
    await tester.pumpWidget(dash(homeData(ticket: ticket, solved: 1), onTicket: (t) => started = t, onTab: (i) => tab = i));
    await tester.pumpAndSettle();
    expect(find.text('Salom, Inomjon'), findsOneWidget);
    expect(find.text('1 ta bilet yechildi, davom etamiz'), findsOneWidget);
    expect(find.text('I'), findsOneWidget); // ism bosh harfi
    expect(find.text('Keyingi bilet'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('13 ta savol'), findsOneWidget);
    expect(find.text('Tayyorgarlikni boshlang'), findsNothing);
    expect(find.text('27 / 1350'), findsOneWidget);
    expect(find.text(' / 20 savol', findRichText: true), findsNothing); // matn TextSpan ichida
    expect(find.textContaining('/ 20 savol', findRichText: true), findsOneWidget);
    expect(find.text('Xatolarim'), findsNothing); // xato yo'q — qator ko'rinmaydi
    await tester.tap(find.text('Biletni boshlash'));
    expect(started?['slug'], 'bilet-2');
    await tester.tap(find.text('I'));
    expect(tab, 4);
  });

  testWidgets('Bosh ekran: yarim qolgan bilet — "Davom ettirish" va yechilganlar soni', (tester) async {
    Map? started;
    final ticket = {
      'slug': 'bilet-7', 'name': '7-bilet', 'number': 7, 'question_count': 15,
      'session': {'id': 9, 'answered_count': 4, 'total_questions': 15},
    };
    final current = {'id': 9, 'mode': 'practice', 'topic': '7-bilet', 'answered_count': 4, 'total_questions': 15, 'time_left': null};
    await tester.pumpWidget(dash(homeData(ticket: ticket, current: current, mistakes: 5), onTicket: (t) => started = t));
    await tester.pumpAndSettle();
    expect(find.text('4 / 15 savol yechildi'), findsOneWidget);
    expect(find.textContaining('Davom ettirish:'), findsNothing); // shu sessiya hero'da — takrorlanmaydi
    expect(find.text('Xatolarim'), findsOneWidget);
    await tester.tap(find.text('Davom ettirish'));
    expect((started?['session'] as Map)['id'], 9);
  });

  testWidgets('Bosh ekran: ochiq imtihon alohida qatorda, hamma bilet tugasa — imtihonga taklif', (tester) async {
    Map? resumed;
    var tab = -1;
    final exam = {'id': 3, 'mode': 'exam', 'topic': null, 'answered_count': 14, 'total_questions': 20, 'time_left': 754};
    await tester.pumpWidget(dash(homeData(current: exam, solved: 91), onResume: (c) => resumed = c, onTab: (i) => tab = i));
    await tester.pumpAndSettle();
    expect(find.text('Imtihonga tayyormisiz?'), findsOneWidget);
    expect(find.text('Hamma biletlar yechildi'), findsOneWidget);
    await tester.tap(find.text('Imtihonni boshlash'));
    expect(tab, 2);
    await tester.tap(find.text('Davom ettirish: Imtihon · 12 daqiqa qoldi'));
    expect(resumed?['id'], 3);
  });

  testWidgets('Bosh ekran: eski server (next_ticket yoʻq) — biletlar roʻyxatiga yoʻnaltiradi', (tester) async {
    var tab = -1;
    final data = homeData()..remove('next_ticket');
    await tester.pumpWidget(dash(data, onTab: (i) => tab = i));
    await tester.pumpAndSettle();
    expect(find.text('Hamma biletlar yechildi'), findsNothing);
    await tester.tap(find.text('Biletni tanlash'));
    expect(tab, 1);
  });

  testWidgets('Yol va belgilar chiziladi (namunadagi SVG koordinatalari)', (tester) async {
    await tester.pumpWidget(_app(Scaffold(
      body: Column(children: [
        const HeroRoad(),
        Row(children: [for (final k in SignKind.values) RoadSign(k)]),
      ]),
    )));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(HeroRoad)), const Size(150, 210));
    expect(tester.getSize(find.byType(RoadSign).first), const Size(46, 44));
  });

  testWidgets('Xatolar mashqi natijasi: hammasi togri — konfetti va tabrik', (tester) async {
    await tester.pumpWidget(_app(const ResultScreen(result: {
      'mode': 'mistakes',
      'status': 'finished',
      'is_passed': null,
      'score': 3,
      'total_questions': 3,
      'percent': 100,
      'elapsed_seconds': 40,
      'topic': null,
      'mistakes': [],
    })));
    expect(find.text('Xatolar ustida ishlash'), findsNWidgets(2)); // AppBar + sarlavha
    expect(find.text('Xatolar yoʻq — barakalla!'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('Yangilash oynasi: versiya, nima yangi, tugmalar', (tester) async {
    AppUpdate upd({bool required = false}) => AppUpdate({
          'version_code': 3,
          'version_name': '0.2.1',
          'notes': 'Xatolarim va kunlik maqsad',
          'apk_url': 'http://x/media/app/p.apk',
          'size': 5 * 1024 * 1024,
          'required': required,
        }, 2);

    await tester.pumpWidget(_app(Scaffold(body: UpdateDialog(update: upd()))));
    expect(find.text('Yangi versiya: 0.2.1'), findsOneWidget);
    expect(find.text('Xatolarim va kunlik maqsad'), findsOneWidget);
    expect(find.text('Hajmi: 5.0 MB'), findsOneWidget);
    expect(find.text('Keyinroq'), findsOneWidget);
    expect(find.text('Yangilash'), findsOneWidget);

    await tester.pumpWidget(_app(Scaffold(body: UpdateDialog(update: upd(required: true)))));
    expect(find.text('Keyinroq'), findsNothing); // majburiy — yopib bo'lmaydi
    expect(find.textContaining('majburiy'), findsOneWidget);
  });

  testWidgets('Reyting: TOP, mening ornim, podium', (tester) async {
    await tester.pumpWidget(_app(Scaffold(
      body: LeaderboardView(
        onSettings: () {},
        data: {
          'week_start': '2026-11-23',
          'week_end': '2026-11-29',
          'top': [
            {'rank': 1, 'name': 'Vali', 'correct': 40, 'is_me': false},
            {'rank': 2, 'name': 'Ali', 'correct': 25, 'is_me': true},
          ],
          'me': {'rank': 2, 'correct': 25},
          'my_correct': 25,
          'hidden': false,
          'participants': 2,
          'to_top': 0,
        },
      ),
    )));
    expect(find.text('23.11 – 29.11'), findsOneWidget);
    expect(find.text('Vali'), findsOneWidget);
    expect(find.text('Siz'), findsOneWidget);
    expect(find.text('oʻrin'), findsOneWidget);
    expect(find.text('ishtirokchi'), findsOneWidget);
  });

  testWidgets('Sozlamalar: vibratsiya va ovoz saqlanadi', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    await tester.pumpWidget(_app(const SettingsScreen()));
    expect(AppSettings.instance.vibration, isTrue);
    expect(AppSettings.instance.sound, isFalse);
    await tester.tap(find.text('Vibratsiya'));
    await tester.tap(find.text('Ovoz'));
    await tester.pump();
    expect(AppSettings.instance.vibration, isFalse);
    expect(AppSettings.instance.sound, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('set_vibration'), isFalse);
    await tester.tap(find.text('Qorongʻi'));
    await tester.pump();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    await tester.scrollUntilVisible(find.text('Hisobdan chiqish'), 300);
    expect(find.text('Hisobdan chiqish'), findsOneWidget);
    expect(prefs.getString('set_theme'), 'dark');
  });

  testWidgets('Qorongi rejim: ranglar almashadi va ekran chiziladi', (tester) async {
    final theme = buildTheme(dark: true);
    expect(AppColors.dark, isTrue);
    expect(AppColors.surface, isNot(const Color(0xFFFFFFFF)));
    await tester.pumpWidget(MaterialApp(theme: theme, home: const ResultScreen(result: {
      'mode': 'exam', 'status': 'finished', 'is_passed': false, 'score': 15, 'total_questions': 20,
      'percent': 75, 'elapsed_seconds': 900, 'topic': null, 'mistakes': [],
    })));
    expect(find.text('Imtihondan oʻtmadingiz'), findsOneWidget);
    buildTheme(); // keyingi testlar uchun yorug' holatga qaytarish
    expect(AppColors.dark, isFalse);
  });
}
