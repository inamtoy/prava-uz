import 'package:flutter/material.dart';

import '../api.dart';
import '../screens/auth.dart';
import '../screens/quiz.dart';
import '../theme.dart';

/// Prava Quiz logotipi (ko'k kvadrat, oq "P" + galochka) — saytdagi static/img/logo.svg dan.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

/// Cheklov belgisi: oq doira, qalin qizil halqa, ichida raqam (20 savol, 25 daqiqa, 2 xato).
class LimitSign extends StatelessWidget {
  const LimitSign({super.key, required this.value, required this.label, this.size = 72});
  final String value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.signWhite,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.danger, width: size / 9),
            ),
            child: Text(value, style: AppText.numMd.c(AppColors.signInk)),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(label, style: AppText.label.c(AppColors.ink2)),
        ],
      );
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

Future<void> startPractice(BuildContext context, String slug) async {
  try {
    final session = await Api.instance.post('/topics/$slug/practice/');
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
