// ignore_for_file: invalid_use_of_visible_for_testing_member, depend_on_referenced_packages
// Ekran suratlari (telefonsiz ko'rib chiqish uchun): haqiqiy Onest shrifti va Material ikonkalari bilan.
//   flutter test test_screens --update-goldens   →   test_screens/out/*.png
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prava_uz/settings.dart';
import 'package:prava_uz/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _root = GlobalKey();

Future<void> loadFonts() async {
  final onest = FontLoader('Onest');
  for (final w in [400, 500, 700]) {
    onest.addFont(rootBundle.load('assets/fonts/Onest-$w.ttf'));
  }
  await onest.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter';
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf').readAsBytesSync())));
  await icons.load();
}

void setUpShots() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    await loadFonts();
  });
  tearDown(() => buildTheme());
}

/// Animatsiyalar tugashi uchun bir nechta kadr (pumpAndSettle emas: taymer va skeletlar to'xtamaydi).
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 15; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Server javoblari: yo'l → JSON (MockClient orqali).
http.Client fakeServer(Map<String, Object?> routes) => MockClient((req) async {
      final path = req.url.path.replaceFirst(RegExp(r'^.*/api/v1'), '');
      final body = routes[path];
      if (body == null) return http.Response('{"error":"404"}', 404);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});
    });

/// Ekranni 360×760 da chizib PNG ga yozadi. `after` — bosish va h.k. (sheet ochish uchun).
void shot(String name, Widget Function() screen,
    {Map<String, Object?> routes = const {}, Future<void> Function(WidgetTester)? after, double height = 760}) {
  for (final dark in [false, true]) {
    testWidgets('shot $name ${dark ? 'dark' : 'light'}', (tester) async {
      tester.view.physicalSize = Size(360 * 2, height * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final theme = buildTheme(dark: dark);
      await http.runWithClient(() async {
        await tester.pumpWidget(RepaintBoundary(key: _root, child: MaterialApp(theme: theme, debugShowCheckedModeBanner: false, home: screen())));
      }, () => fakeServer(routes));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await _settle(tester);
      if (after != null) {
        await after(tester);
        await _settle(tester);
      }
      expect(tester.takeException(), isNull);
      await expectLater(find.byKey(_root), matchesGoldenFile('out/$name-${dark ? 'dark' : 'light'}.png'));
    });
  }
}
