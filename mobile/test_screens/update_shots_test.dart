import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/updater.dart';
import 'package:prava_uz/widgets/update_dialog.dart';

import 'shots.dart';

AppUpdate _u({bool required = false}) => AppUpdate({
      'version_code': 30,
      'version_name': '0.2.8',
      'notes': 'Barcha ekranlar yangi dizaynda. Xatolar tahlili qulayroq.',
      'apk_url': 'https://example.invalid/app.apk',
      'size': 24 * 1024 * 1024,
      'required': required,
    }, 29);

Widget _host(AppUpdate u) => Scaffold(
      body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => showUpdateDialog(c, u), child: const Text('ochish')))),
      bottomNavigationBar: UpdateBar(update: u, onTap: () {}),
    );

void main() {
  setUpShots();
  shot('update', () => _host(_u()), after: (t) => t.tap(find.text('ochish')));
  shot('update-required', () => _host(_u(required: true)), after: (t) => t.tap(find.text('ochish')));
}
