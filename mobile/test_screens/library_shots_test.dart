import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/quiz.dart';
import 'package:prava_uz/screens/saved.dart';
import 'package:prava_uz/screens/signs.dart';
import 'package:prava_uz/screens/themes.dart';

import 'fixtures.dart';
import 'shots.dart';

void main() {
  setUpShots();
  shot('saved', () => const SavedScreen(), routes: {'/saved/': questionList()}, after: (t) => t.tap(find.text('Javobni koʻrish').first));
  shot('report', () => QuizScreen(session: practiceSession()), after: (t) => t.tap(find.byTooltip('Xato haqida xabar berish')));
  shot('themes', () => const Scaffold(body: SafeArea(child: ThemesTab())), routes: {'/themes/': themesList()});
  shot('signs', () => const SignsScreen(), routes: {'/signs/': signsData()});
  shot('sign-sheet', () => const SignsScreen(), routes: {'/signs/': signsData()}, after: (t) => t.tap(find.text('Xavfli burilish')));
  shot('quiz-actions', () => QuizScreen(session: examSession()));
}
