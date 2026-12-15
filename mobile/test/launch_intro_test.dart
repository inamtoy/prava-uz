import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/widgets/launch_intro.dart';

const _skip = ValueKey('launch-intro-skip');

/// Ilova o'rnida: holatini (yaratilish sonini) eslab qoladigan ekran.
class _Screen extends StatefulWidget {
  const _Screen();
  static int created = 0;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  @override
  void initState() {
    super.initState();
    _Screen.created++;
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ILOVA')));
}

Widget _app({Key? key}) => MaterialApp(
  key: key,
  builder: (context, child) => LaunchIntro(child: child!),
  home: const _Screen(),
);

void main() {
  setUp(() {
    LaunchIntro.debugReset();
    AppSettings.instance.animations = true;
    _Screen.created = 0;
  });

  testWidgets('animatsiya 1100 ms da tugaydi, ilova darhol quriladi va qayta yaratilmaydi', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('ILOVA'), findsOneWidget); // animatsiya ostida darhol qurilgan
    expect(find.byKey(_skip), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(_skip), findsOneWidget);
    expect(LaunchIntro.isDone, isFalse);

    // Ticker birinchi kadrdan keyin boshlanadi — qolgan vaqt + bir kadr
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
    expect(LaunchIntro.isDone, isTrue);
    expect(_Screen.created, 1); // daraxt o'zgarmadi — ekran holati saqlandi
  });

  testWidgets('ekranga bosilsa animatsiya darhol tugaydi', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byKey(_skip));
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
    expect(LaunchIntro.isDone, isTrue);
    expect(_Screen.created, 1);
    await tester.pump(const Duration(seconds: 2)); // qolgan kadrlar yo'q
    expect(find.byKey(_skip), findsNothing);
  });

  testWidgets('"Animatsiyalar" o\'chiq bo\'lsa — animatsiyasiz', (tester) async {
    AppSettings.instance.animations = false;
    await tester.pumpWidget(_app());
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
    expect(LaunchIntro.isDone, isTrue);
  });

  testWidgets('telefonda animatsiyalar o\'chirilgan bo\'lsa — animatsiyasiz', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const _NoMotion();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    expect(LaunchIntro.willPlay, isFalse);
    await tester.pumpWidget(_app());
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
  });

  testWidgets('qayta takrorlanmaydi (login/logout, mavzu, ilova qayta qurilganda)', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(kIntroDuration);
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
    expect(LaunchIntro.willPlay, isFalse);

    // Butun ilova yangi kalit bilan qayta yaratiladi — animatsiya yana chiqmasligi kerak
    await tester.pumpWidget(_app(key: UniqueKey()));
    await tester.pump();
    expect(find.byKey(_skip), findsNothing);
  });

  test('P native splash niqobiga (Android 12: 288 dp ichida 192 dp doira) sig\'adi', () {
    const k = kLogoBox / 512 * kLogoInnerScale; // 512 birlik → dp
    var far = 0.0;
    for (final m in logoPPath().computeMetrics()) {
      for (var d = 0.0; d <= m.length; d += 1) {
        final pos = m.getTangentForOffset(d)!.position;
        far = far > (pos - const Offset(256, 256)).distance ? far : (pos - const Offset(256, 256)).distance;
      }
    }
    expect(far * k, lessThanOrEqualTo(96));
    expect(logoPPath().getBounds().contains(logoCheckPath().getBounds().center), isTrue);
  });
}

class _NoMotion implements AccessibilityFeatures {
  const _NoMotion();
  @override
  bool get disableAnimations => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
