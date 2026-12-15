// Suratlar uchun namuna ma'lumotlar — faqat test; ilovada ko'rsatilmaydi.
Map<String, dynamic> quizItem(int n, {bool answered = false, bool correct = false, String? image}) => {
      'question_id': n,
      'order': n,
      'text': 'Chorrahada qaysi transport vositasi birinchi boʻlib harakatlanishi kerak?',
      'image': image,
      'answers': [
        {'id': n * 10 + 1, 'text': 'Tramvay'},
        {'id': n * 10 + 2, 'text': 'Yengil avtomobil, chunki u asosiy yoʻlda'},
        {'id': n * 10 + 3, 'text': 'Avtobus'},
        {'id': n * 10 + 4, 'text': 'Hammasi bir vaqtda'},
      ],
      'answered': answered,
      if (answered) ...{
        'is_correct': correct,
        'selected_answer_id': n * 10 + 2,
        'correct_answer_id': correct ? n * 10 + 2 : n * 10 + 1,
        'explanation': 'Teng ahamiyatli yoʻllar chorrahasida tramvay relssiz transportga nisbatan ustunlikka ega.',
      },
    };

Map<String, dynamic> examSession({int answered = 6}) => {
      'id': 1,
      'mode': 'exam',
      'time_left': 1234,
      'items': [for (var i = 1; i <= 20; i++) quizItem(i, answered: i <= answered, correct: i != 3)],
    };

Map<String, dynamic> practiceSession({bool answered = false, bool correct = false}) => {
      'id': 2,
      'mode': 'practice',
      'time_left': null,
      // Javob berilgan holat ko'rinsin: ekran birinchi javobsiz savoldan ochiladi
      'items': answered
          ? [quizItem(1), quizItem(2, answered: true, correct: correct, image: 'https://x/rasm.png')]
          : [quizItem(1, image: 'https://x/rasm.png'), quizItem(2), quizItem(3)],
    };

List<Map<String, dynamic>> topicsList() => [
      for (var i = 1; i <= 24; i++)
        {
          'slug': 'bilet-$i',
          'name': '$i-bilet',
          'order': i,
          'question_count': 20,
          'progress': i <= 5 ? 100 : (i == 6 ? 45 : (i == 7 ? 10 : 0)),
        },
    ];

const examConfig = {'exam_question_count': 20, 'exam_duration_seconds': 1500, 'exam_max_mistakes': 2};
