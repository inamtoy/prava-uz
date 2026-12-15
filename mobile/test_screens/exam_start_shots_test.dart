import 'package:prava_uz/screens/exam_start.dart';

import 'fixtures.dart';
import 'shots.dart';

void main() {
  setUpShots();
  shot('exam-start', () => const ExamStartScreen(), routes: {'/config/': examConfig, '/exams/': {'current': null}});
  shot('exam-resume', () => const ExamStartScreen(), routes: {
    '/config/': examConfig,
    '/exams/': {'current': {'id': 5, 'started_at': '2026-12-15T09:40:00Z'}},
  });
  shot('exam-error', () => const ExamStartScreen());
}
