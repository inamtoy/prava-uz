import 'package:flutter_test/flutter_test.dart';
import 'package:prava_uz/screens/quiz.dart';

import 'fixtures.dart';
import 'shots.dart';

void main() {
  setUpShots();
  shot('quiz-idle', () => QuizScreen(session: practiceSession()));
  // Javob berilgan savol (xato) — savollar xaritasidan 2-savolga o'tiladi
  shot('quiz-wrong', () => QuizScreen(session: practiceSession(answered: true)), after: (t) => t.tap(find.text('2')));
  shot('quiz-right', () => QuizScreen(session: practiceSession(answered: true, correct: true)), after: (t) => t.tap(find.text('2')));
  shot('quiz-exam', () => QuizScreen(session: examSession()));
  shot('quiz-finish-sheet', () => QuizScreen(session: examSession()), after: (t) => t.tap(find.text('Yakunlash').first));
}
