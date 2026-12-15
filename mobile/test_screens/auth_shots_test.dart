import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/auth.dart';

import 'shots.dart';

void main() {
  setUpShots();
  shot('login', () => const LoginScreen());
  shot('login-error', () => const LoginScreen(), after: (t) => t.tap(find.text('Kirish')));
  shot('register', () => const RegisterScreen(), height: 900);
}
