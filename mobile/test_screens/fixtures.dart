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

Map<String, dynamic> profileStats({bool empty = false}) => {
      'total_exams': empty ? 0 : 14,
      'passed_exams': empty ? 0 : 9,
      'average_percent': empty ? 0 : 84,
      'best_percent': empty ? 0 : 100,
      'recent_exams': empty
          ? []
          : [
              {'id': 1, 'mode': 'exam', 'is_passed': true, 'score': 19, 'total_questions': 20, 'started_at': '2026-12-14T10:12:00Z', 'topic': null},
              {'id': 2, 'mode': 'exam', 'is_passed': false, 'score': 16, 'total_questions': 20, 'started_at': '2026-12-13T18:40:00Z', 'topic': null},
              {'id': 3, 'mode': 'practice', 'is_passed': null, 'score': 12, 'total_questions': 15, 'started_at': '2026-12-12T08:05:00Z', 'topic': '12-bilet'},
            ],
      'practiced_topics': empty
          ? []
          : [for (var i = 1; i <= 7; i++) {'slug': 'bilet-$i', 'name': '$i-bilet', 'percent': [100, 95, 80, 60, 45, 30, 20][i - 1]}],
      'weakest_topics': empty
          ? []
          : [
              {'slug': 'bilet-7', 'name': '7-bilet', 'percent': 20},
              {'slug': 'bilet-6', 'name': '6-bilet', 'percent': 30},
            ],
    };

Map<String, dynamic> questionList({bool hidden = false}) => {
      'total': 2,
      'answers_hidden': hidden,
      'results': [
        for (var n = 1; n <= 2; n++)
          {
            'question_id': 6100 + n,
            'topic': '$n-bilet',
            'text': 'Chorrahada qaysi transport vositasi birinchi boʻlib harakatlanishi kerak?',
            'image': null,
            'is_saved': true,
            'answers': [
              {'id': n * 10 + 1, 'text': 'Tramvay'},
              {'id': n * 10 + 2, 'text': 'Yengil avtomobil, chunki u asosiy yoʻlda'},
            ],
            if (!hidden) ...{'correct_answer_id': n * 10 + 1, 'explanation': 'Teng ahamiyatli chorrahada tramvay ustun.'},
          },
      ],
    };

List<Map<String, dynamic>> themesList() => [
      for (final (slug, name, count, solved) in [
        ('umumiy', 'Umumiy qoidalar va atamalar', 53, 53),
        ('belgilar', 'Yoʻl belgilari', 290, 36),
        ('manevr', 'Burilish, qayrilish va harakat boʻlaklari', 119, 0),
        ('yuk', 'Yuk, yoʻlovchi tashish va shatakka olish', 69, 12),
      ])
        {'slug': slug, 'name': name, 'question_count': count, 'solved': solved, 'progress': (solved * 100 / count).round()},
    ];

Map<String, dynamic> signsData() => {
      'practice_theme': 'belgilar',
      'groups': [
        {
          'slug': 'ogohlantiruvchi',
          'name': 'Ogohlantiruvchi belgilar',
          'short': 'Ogohlantiruvchi',
          'summary': 'Oldinda xavfli joy borligini bildiradi.',
          'signs': [
            {
              'code': '1.11.1, 1.11.2',
              'name': 'Xavfli burilish',
              'text': 'Radiusi kichik yoki koʻrinishi cheklangan burilish.',
              'search': '1.11.1, 1.11.2 1.11.1 1.11.2 xavfli burilish',
              'images': [
                {'code': '1.11.1', 'url': 'https://example.test/a.webp'},
                {'code': '1.11.2', 'url': 'https://example.test/b.webp'},
              ],
            },
          ],
        },
        {
          'slug': 'taqiqlovchi',
          'name': 'Taqiqlovchi belgilar',
          'short': 'Taqiqlovchi',
          'summary': 'Harakatni taqiqlaydi yoki cheklaydi.',
          'signs': [
            {
              'code': '3.33',
              'name': 'Portlovchi va tez alangalanuvchi yuk tashiyotgan transport harakati taqiqlangan',
              'text': 'Portlovchi yoki tez yonuvchi yuk ortgan transport kirmaydi.',
              'search': '3.33 3.33 portlovchi va tez alangalanuvchi yuk',
              'images': [
                {'code': '3.33', 'url': 'https://example.test/c.webp'},
              ],
            },
          ],
        },
      ],
      'credits': [
        {'code': '3.33', 'title': 'RU road sign 3.33.svg', 'author': 'Muallif', 'license': 'CC BY-SA 3.0', 'license_url': 'https://creativecommons.org/licenses/by-sa/3.0/', 'url': 'https://commons.wikimedia.org/wiki/File:RU_road_sign_3.33.svg'},
      ],
    };
