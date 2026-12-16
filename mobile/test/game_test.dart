// 3D avtodrom: bosh sahifadagi "Haydash" kartasi, GameScreen holatlari va tizim UI'ni tiklash.
// WebView testda ishlamaydi — GameScreen'ga soxta host beriladi.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prava_uz/screens/game.dart';
import 'package:prava_uz/screens/home.dart';
import 'package:prava_uz/screens/home_shell.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_screens/shots.dart' show fakeServer;

class FakeHost implements GameHost {
  FakeHost(this.onMessage, this.onLoadError);
  final ValueChanged<String> onMessage;
  final VoidCallback onLoadError;
  int loads = 0;
  final runs = <String>[];

  @override
  Widget view() => const SizedBox.expand(key: Key('game-view'));

  @override
  Future<void> load() async => loads++;

  @override
  Future<void> run(String js) async => runs.add(js);
}

late FakeHost host;

GameHost fakeFactory({required ValueChanged<String> onMessage, required VoidCallback onLoadError}) =>
    host = FakeHost(onMessage, onLoadError);

/// Platforma chaqiruvlari (orientatsiya, tizim panellari, keepScreenOn) yoziladi.
final calls = <MethodCall>[];

Future<void> _pump(WidgetTester tester, Widget home, {bool dark = false, double textScale = 1, Size size = const Size(360, 760)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  calls.clear();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
    calls.add(c);
    return null;
  });
  messenger.setMockMethodCallHandler(const MethodChannel('uz.prava/updater'), (c) async {
    calls.add(c);
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    messenger.setMockMethodCallHandler(const MethodChannel('uz.prava/updater'), null);
  });
  await http.runWithClient(
    () => tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(dark: dark),
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
    () => fakeServer(const {}),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
  });
  tearDown(() => buildTheme());

  testWidgets('Bosh sahifadagi "Haydash" kartasi GameScreen\'ni ochadi va bosh sahifaga qaytadi', (tester) async {
    await _pump(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: DriveCard(
              onTap: () => GameScreen.open(context, builder: (_) => const GameScreen(hostFactory: fakeFactory)),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Haydash'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Maydon yuklanmoqda…'), findsOneWidget);
    expect(host.loads, 1);

    host.onMessage('ready');
    await tester.pump();
    expect(find.text('Maydon yuklanmoqda…'), findsNothing);

    host.onMessage('exit'); // o'yindagi "Chiqish"
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsNothing);
    expect(find.byType(DriveCard), findsOneWidget);
  });

  testWidgets('Pastki menyu o\'zgarmagan: 5 ta tugma', (tester) async {
    await _pump(tester, const HomeShell());
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Haydash')), findsNothing);
  });

  group('GameScreen', () {
    Future<void> openGame(WidgetTester tester, {Duration timeout = const Duration(seconds: 20)}) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GameScreen(hostFactory: fakeFactory, loadTimeout: timeout),
                  ),
                ),
                child: const Text('ochish'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ochish'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    List<Object?> argsOf(String method) => [
      for (final c in calls)
        if (c.method == method) c.arguments,
    ];

    testWidgets('ochilganda gorizontal + immersive, chiqqanda hammasi tiklanadi', (tester) async {
      await openGame(tester);
      expect(argsOf('SystemChrome.setPreferredOrientations').last, ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight']);
      expect(argsOf('SystemChrome.setEnabledSystemUIMode').last, 'SystemUiMode.immersiveSticky');
      expect(argsOf('keepScreenOn').last, {'on': true});

      host.onMessage('ready');
      await tester.pump();
      host.onMessage('exit');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameScreen), findsNothing);
      expect(argsOf('SystemChrome.setPreferredOrientations').last, isEmpty); // ilova orientatsiyani cheklamaydi
      expect(argsOf('SystemChrome.setEnabledSystemUIOverlays').last, ['SystemUiOverlay.top', 'SystemUiOverlay.bottom']);
      expect(argsOf('SystemChrome.setSystemUIOverlayStyle'), isNotEmpty);
      expect(argsOf('keepScreenOn').last, {'on': false});
    });

    testWidgets('orqaga: o\'yin tayyor bo\'lsa back() chaqiriladi, ekran yopilmaydi', (tester) async {
      await openGame(tester);
      host.onMessage('ready');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(host.runs.last, contains('avtodromApp.back()'));
    });

    testWidgets('orqaga: yuklanayotganda darhol chiqadi va tiklanadi', (tester) async {
      await openGame(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameScreen), findsNothing);
      expect(argsOf('SystemChrome.setPreferredOrientations').last, isEmpty);
    });

    testWidgets('fonga o\'tganda pause()', (tester) async {
      await openGame(tester);
      host.onMessage('ready');
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(host.runs.last, contains('avtodromApp.pause()'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('20 s da tayyor bo\'lmasa — xabar, "Qayta urinish" va "Chiqish"', (tester) async {
      await openGame(tester);
      await tester.pump(const Duration(seconds: 20));
      expect(find.text('Maydon juda uzoq yuklanmoqda'), findsOneWidget);
      await tester.tap(find.text('Qayta urinish'));
      await tester.pump();
      expect(find.text('Maydon yuklanmoqda…'), findsOneWidget);
      expect(host.loads, 2);

      host.onMessage('error:webgl');
      await tester.pump();
      expect(find.text('Telefon 3D grafikani qoʻllamaydi'), findsOneWidget);
      await tester.tap(find.text('Chiqish'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameScreen), findsNothing);
    });

    testWidgets('xato ekrani gorizontal kichik telefonda overflow\'siz', (tester) async {
      await openGame(tester);
      tester.view.physicalSize = const Size(640, 320);
      host.onMessage('error:context');
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('3D grafika toʻxtab qoldi'), findsOneWidget);
    });
  });

  test('faqat o\'yin sahifasiga ruxsat', () {
    expect(GameScreen.isGameUrl('file:///android_asset/flutter_assets/assets/game/index.html'), isTrue);
    expect(
      GameScreen.isGameUrl('file:///var/containers/Bundle/App.app/Frameworks/App.framework/flutter_assets/assets/game/index.html'),
      isTrue,
    );
    expect(GameScreen.isGameUrl('https://example.com/'), isFalse);
    expect(GameScreen.isGameUrl('intent://scan/#Intent;end'), isFalse);
    expect(GameScreen.isGameUrl('file:///sdcard/flutter_assets/assets/game/other.html'), isFalse);
  });
}
