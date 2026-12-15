import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/api.dart';
import 'package:prava_uz/screens/settings.dart';

import 'shots.dart';

void main() {
  setUpShots();
  Api.instance.user = {'first_name': 'Inomjon', 'username': 'inomjon', 'email': 'demo@prava.uz', 'daily_goal': 20, 'daily_goal_choices': [10, 20, 30, 50]};
  shot('settings', () => const SettingsScreen(), height: 1100);
  shot('sheet-goal', () => const SettingsScreen(), after: (t) => t.tap(find.text('Kunlik maqsad')));
  shot('sheet-password', () => const SettingsScreen(), after: (t) => t.tap(find.text('Parolni oʻzgartirish')));
  shot('sheet-logout', () => const SettingsScreen(), height: 1100, after: (t) => t.tap(find.text('Hisobdan chiqish')));
}
