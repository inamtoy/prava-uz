import 'package:flutter/material.dart';

import '../api.dart';
import '../screens/auth.dart';
import '../screens/quiz.dart';

/// Prava Quiz logotipi (ko'k kvadrat, oq "P" + galochka) — saytdagi static/img/logo.svg dan.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

void showError(BuildContext context, Object error) {
  if (error is ApiException && error.unauthorized) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error.toString())));
}

void showNote(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Bilet (`topics`) yoki mavzu (`themes`) bo'yicha mashq.
Future<void> startPractice(BuildContext context, String slug, {String kind = 'topics'}) async {
  try {
    final session = await Api.instance.post('/$kind/$slug/practice/');
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => QuizScreen(session: session)));
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

String formatSeconds(int s) {
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final sec = (s % 60).toString().padLeft(2, '0');
  return '$m:$sec';
}

/// '2027-01-31' → '31.01.2027'
String formatDate(String iso) => iso.split('-').reversed.join('.');
