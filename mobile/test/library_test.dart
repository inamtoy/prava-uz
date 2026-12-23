import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prava_uz/api.dart';
import 'package:prava_uz/screens/quiz.dart';
import 'package:prava_uz/screens/saved.dart';
import 'package:prava_uz/screens/search.dart';
import 'package:prava_uz/screens/settings.dart';
import 'package:prava_uz/screens/signs.dart';
import 'package:prava_uz/screens/topics.dart';

import '../test_screens/fixtures.dart';

/// Saqlash, xabar, qidiruv va imtihon sanasi: so'rovlar soxta serverga yoziladi.
void main() {
  late List<(String, Map)> posts;
  late List<String> gets;

  Future<void> run(Future<void> Function() body, Map<String, Object> routes) => http.runWithClient(
        body,
        () => MockClient((req) async {
          final path = req.url.path.replaceFirst(RegExp(r'^.*/api/v1'), '');
          if (req.method == 'POST') posts.add((path, jsonDecode(req.body) as Map));
          if (req.method == 'GET') gets.add('$path?${req.url.query}');
          return http.Response.bytes(utf8.encode(jsonEncode(routes[path] ?? {'ok': true})), 200);
        }),
      );

  setUp(() {
    posts = [];
    gets = [];
    Api.instance.user = {'username': 'ali'};
  });
  tearDown(() => Api.instance.user = null);

  testWidgets('Test ekrani: savol saqlanadi, ikkinchi bosishda olib tashlanadi', (t) => run(() async {
        await t.pumpWidget(MaterialApp(home: QuizScreen(session: {'id': 1, 'mode': 'practice', 'items': [quizItem(7)]})));
        await t.tap(find.byTooltip('Savolni saqlash'));
        await t.pump();
        await t.pump();
        expect(posts.single.$1, '/questions/7/save/');
        expect(posts.single.$2, {'saved': true});
        await t.tap(find.byTooltip('Saqlanganlardan olib tashlash'));
        await t.pump();
        await t.pump();
        expect(posts.last.$2, {'saved': false});
        await t.pumpAndSettle();
      }, {}));

  testWidgets('Xabar: sabab tanlanmasa yuborilmaydi, tanlansa yuboriladi', (t) => run(() async {
        await t.pumpWidget(MaterialApp(home: QuizScreen(session: {'id': 1, 'mode': 'practice', 'items': [quizItem(7)]})));
        await t.tap(find.byTooltip('Xato haqida xabar berish'));
        await t.pumpAndSettle();
        await t.tap(find.text('Yuborish'));
        await t.pump();
        expect(find.text('Xabar sababini tanlang.'), findsOneWidget);
        expect(posts, isEmpty);
        await t.tap(find.text('Rasm savolga mos emas'));
        await t.pump();
        await t.ensureVisible(find.text('Yuborish'));
        await t.tap(find.text('Yuborish'));
        await t.pumpAndSettle();
        expect(posts.single.$1, '/questions/7/report/');
        expect(posts.single.$2, {'reason': 'image', 'comment': ''});
        expect(find.text('Savolda xato bormi?'), findsNothing);
      }, {}));

  testWidgets('Qidiruv: yozish toʻxtagach bitta soʻrov, natija ochiladi', (t) => run(() async {
        await t.pumpWidget(const MaterialApp(home: SearchScreen()));
        await t.enterText(find.byType(TextField), 'quv');
        await t.pump(const Duration(milliseconds: 100));
        await t.enterText(find.byType(TextField), "quvib o'tish");
        await t.pump(const Duration(milliseconds: 500));
        await t.pumpAndSettle();
        expect(gets.length, 1);
        expect(find.text('2 ta savol topildi'), findsOneWidget);
        await t.tap(find.text('Javobni koʻrish').first);
        await t.pump();
        expect(find.text('Teng ahamiyatli chorrahada tramvay ustun.'), findsOneWidget);
      }, {'/questions/search/': questionList()}));

  testWidgets('Imtihon ketayotganda toʻgʻri javob belgilanmaydi', (t) => run(() async {
        await t.pumpWidget(const MaterialApp(home: SavedScreen()));
        await t.pumpAndSettle();
        expect(find.textContaining('Imtihon ketmoqda'), findsOneWidget);
        await t.tap(find.text('Variantlarni koʻrish').first);
        await t.pump();
        expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      }, {'/saved/': questionList(hidden: true)}));

  testWidgets('Imtihon sanasi: oʻzbekcha kalendar, bugun saqlanadi', (t) => run(() async {
        late BuildContext ctx;
        await t.pumpWidget(MaterialApp(
          locale: const Locale('uz'),
          supportedLocales: const [Locale('uz')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          })),
        ));
        final result = pickExamDate(ctx);
        await t.pumpAndSettle();
        expect(find.text('Imtihon sanasi'), findsOneWidget);
        await t.tap(find.text('Saqlash'));
        await t.pumpAndSettle();
        expect(await result, isTrue);
        final now = DateTime.now();
        expect(posts.single.$2['exam_date'], DateTime(now.year, now.month, now.day).toIso8601String().substring(0, 10));
      }, {'/me/exam-date/': {'ok': true, 'exam_date': '2027-01-31', 'exam_days_left': 39}}));

  testWidgets('Mavzular yorligʻi: roʻyxat ochiladi va mavzu boʻyicha mashq boshlanadi', (t) => run(() async {
        await t.pumpWidget(const MaterialApp(home: TopicsScreen()));
        await t.pumpAndSettle();
        await t.tap(find.text('Mavzular'));
        await t.pumpAndSettle();
        expect(find.text('36 / 290 savol · 12%'), findsOneWidget);
        await t.tap(find.text('Yoʻl belgilari'));
        await t.pumpAndSettle();
        expect(posts.single.$1, '/themes/belgilar/practice/');
        expect(find.byType(QuizScreen), findsOneWidget);
      }, {'/topics/': topicsList(), '/themes/': themesList(), '/themes/belgilar/practice/': {'id': 1, 'mode': 'theme', 'items': [quizItem(7)]}}));

  testWidgets('Yoʻl belgilari: qidiruv, guruh, katta rasm va mashq', (t) => run(() async {
        await t.pumpWidget(const MaterialApp(home: SignsScreen()));
        await t.pumpAndSettle();
        expect(find.text('Xavfli burilish'), findsOneWidget);
        await t.enterText(find.byType(TextField), '3.3');
        await t.pumpAndSettle();
        expect(find.text('Xavfli burilish'), findsNothing);
        expect(find.text('3.33'), findsOneWidget);
        await t.enterText(find.byType(TextField), 'yoʻq belgi');
        await t.pumpAndSettle();
        expect(find.text('Bunday belgi topilmadi'), findsOneWidget);
        await t.enterText(find.byType(TextField), '');
        await t.pumpAndSettle();
        await t.tap(find.widgetWithText(ChoiceChip, 'Ogohlantiruvchi'));
        await t.pumpAndSettle();
        expect(find.text('3.33'), findsNothing);
        await t.tap(find.text('Xavfli burilish'));
        await t.pumpAndSettle();
        expect(find.text('Radiusi kichik yoki koʻrinishi cheklangan burilish.'), findsOneWidget);
        await t.tapAt(const Offset(20, 20));
        await t.pumpAndSettle();
        await t.tap(find.text('Belgilar boʻyicha mashq'));
        await t.pumpAndSettle();
        expect(posts.single.$1, '/themes/belgilar/practice/');
      }, {'/signs/': signsData(), '/themes/belgilar/practice/': {'id': 1, 'mode': 'theme', 'items': [quizItem(7)]}}));

  test('Belgi raqami soʻz boshidan mos keladi', () {
    expect(signMatches('3.20 quvib otish', normalizeSignQuery('3.2')), isTrue);
    expect(signMatches('5.13.2 bekat', normalizeSignQuery('3.2')), isFalse);
    expect(signMatches('3.20 quvib otish', normalizeSignQuery('Quvib oʻtish')), isTrue);
  });
}
