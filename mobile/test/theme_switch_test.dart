import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/main.dart';
import 'package:prava_uz/screens/settings.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mavzu almashinuvi: holat saqlanadi, ranglar bir kadrda, bitta 200 ms o'tish, "Tizim" ortiqcha chizmaydi.
void main() {
  Future<NavigatorState> openSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const PravaApp());
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    await tester.pumpAndSettle();
    return nav;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
  });
  tearDown(() {
    AppSettings.instance.themeMode = ThemeMode.system;
    buildTheme();
  });

  testWidgets('Yorug\' ↔ Qorong\'i: holat va scroll saqlanadi, ranglar bir kadrda, so\'nish 200 ms', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openSettings(tester);
    final stateBefore = tester.state(find.byType(SettingsScreen));
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scrollable.position.jumpTo(40);
    await tester.pump();

    for (final (label, dark) in const [('Qorongʻi', true), ('Yorugʻ', false), ('Qorongʻi', true)]) {
      await tester.tap(find.text(label));
      await tester.pump(); // bitta kadr
      expect(AppColors.dark, dark);
      // Ekran foni (Theme) va AppColors bir kadrda — Theme'ning o'z lerpi yo'q
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      final bg = Theme.of(tester.element(find.byWidget(scaffold))).scaffoldBackgroundColor;
      expect(bg, AppColors.bg);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(RawImage), findsOneWidget, reason: 'eski kadr surati so\'nib bormoqda (bitta o\'tish)');
      await tester.pump(const Duration(milliseconds: 99));
      await tester.pump(const Duration(milliseconds: 2));
      expect(find.byType(RawImage), findsNothing, reason: 'surat 200 ms dan keyin olib tashlanadi');
    }
    expect(tester.state(find.byType(SettingsScreen)), same(stateBefore), reason: 'ekran qayta yaratilmaydi');
    expect(scrollable.position.pixels, 40);
    await tester.pump(const Duration(milliseconds: 50));
    expect((await SharedPreferences.getInstance()).getString('set_theme'), 'dark');
  });

  testWidgets('Tez-tez ketma-ket bosish: oxirgi tanlov qoladi, xato yo\'q', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openSettings(tester);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text(['Qorongʻi', 'Yorugʻ', 'Tizim'][i % 3]));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.tap(find.text('Qorongʻi'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    expect(AppColors.dark, isTrue);
    expect(find.byType(RawImage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Tizim" telefon mavzusi bilan bir xil: ranglar o\'zgarmaydi, o\'tish yo\'q', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    AppSettings.instance.themeMode = ThemeMode.dark;
    await openSettings(tester);
    expect(AppColors.dark, isTrue);
    await tester.tap(find.text('Tizim'));
    await tester.pump();
    expect(AppSettings.instance.themeMode, ThemeMode.system);
    expect(AppColors.dark, isTrue);
    expect(find.byType(RawImage), findsNothing, reason: 'faqat tanlov ramkasi o\'zgaradi');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RawImage), findsNothing); // (qolgan animatsiya — faqat bosish to'lqini)
  });

  testWidgets('"Tizim" tanlangan, telefon rejimi o\'zgarsa — ilova ham almashadi', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await openSettings(tester);
    expect(AppColors.dark, isFalse);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    expect(AppColors.dark, isTrue);
    await tester.pumpAndSettle();
  });

  test('Saqlangan mavzu runApp\'dan oldin o\'qiladi (birinchi kadr to\'g\'ri)', () async {
    SharedPreferences.setMockInitialValues({'set_theme': 'dark'});
    await AppSettings.instance.load();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    expect(AppSettings.instance.resolveDark(), isTrue);
  });
}
