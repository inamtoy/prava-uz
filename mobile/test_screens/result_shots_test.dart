import 'package:prava_uz/screens/result.dart';

import 'shots.dart';

Map<String, dynamic> _result({String mode = 'exam', bool passed = false, int score = 15, bool expired = false, int mistakes = 2}) => {
      'mode': mode,
      'status': expired ? 'expired' : 'finished',
      'is_passed': passed,
      'score': score,
      'total_questions': 20,
      'percent': score * 5,
      'mistakes_count': 20 - score,
      'elapsed_seconds': 1312,
      'topic': mode == 'practice' ? '12-bilet' : null,
      'mistakes': [
        for (var i = 0; i < mistakes; i++)
          {
            'order': 3 + i * 4,
            'text': 'Qaysi holatda haydovchi ogohlantiruvchi tovush signalidan foydalanishi mumkin?',
            'image': null,
            'selected_answer': i == 0 ? null : 'Aholi punktida har doim',
            'correct_answer': 'Yoʻl-transport hodisasining oldini olish uchun',
            'explanation': 'Tovush signali faqat xavfning oldini olish uchun beriladi.',
          },
      ],
    };

void main() {
  setUpShots();
  shot('result-fail', () => ResultScreen(result: _result(expired: true)));
  shot('result-pass', () => ResultScreen(result: _result(passed: true, score: 19, mistakes: 1)));
  shot('result-practice-perfect', () => ResultScreen(result: _result(mode: 'practice', score: 20, mistakes: 0)));
}
