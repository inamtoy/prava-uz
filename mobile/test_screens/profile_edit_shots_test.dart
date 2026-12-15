import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/api.dart';
import 'package:prava_uz/screens/profile_edit.dart';

import 'shots.dart';

void main() {
  setUpShots();
  Api.instance.user = {'first_name': 'Inomjon', 'username': 'inomjon', 'email': 'demo@prava.uz'};
  shot('profile-edit', () => const ProfileEditScreen());
  shot('profile-edit-error', () => const ProfileEditScreen(), after: (t) async {
    await t.enterText(find.byType(TextField).first, '');
    await t.tap(find.text('Saqlash'));
  });
}
