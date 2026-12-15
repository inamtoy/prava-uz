import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'quiz.dart';

/// Imtihon haqida ma'lumot (20 savol, 25 daqiqa, 2 xato) va "Boshlash" / "Davom ettirish".
class ExamStartScreen extends StatefulWidget {
  const ExamStartScreen({super.key});

  @override
  State<ExamStartScreen> createState() => _ExamStartScreenState();
}

class _ExamStartScreenState extends State<ExamStartScreen> {
  late Future<List<dynamic>> _future = _load();
  bool _busy = false;

  Future<List<dynamic>> _load() => Future.wait([Api.instance.get('/config/'), Api.instance.get('/exams/')]);

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _start() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final session = await Api.instance.post('/exams/');
      if (!mounted) return;
      if (session['resumed'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sizda tugallanmagan imtihon bor — davom ettiryapsiz.')));
      }
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => QuizScreen(session: session)));
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _time(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Imtihon')),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const SkeletonPage(cards: 2);
          if (snap.hasError) return ErrorState(error: snap.error, onRetry: _reload);
          final cfg = snap.data![0] as Map;
          final current = (snap.data![1] as Map)['current'] as Map?;
          final count = cfg['exam_question_count'] as int;
          final minutes = (cfg['exam_duration_seconds'] as int) ~/ 60;
          final mistakes = cfg['exam_max_mistakes'] as int;
          return ScreenList(
            children: [
              // Hero: shartlar (serverdagi sozlamadan) va yagona asosiy tugma
              HeroPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 80),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(current != null ? 'Tugallanmagan imtihon' : 'Haqiqiy imtihon sharoitida', style: HeroPanel.sub),
                          const SizedBox(height: AppSpace.xs),
                          Text(current != null ? 'Davom ettiring' : 'Oʻzingizni sinang', style: HeroPanel.title),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    FigureRow(
                      children: [
                        FigureTile(value: '$count', label: 'savol', onHero: true),
                        FigureTile(value: '$minutes', label: 'daqiqa', onHero: true),
                        FigureTile(value: '$mistakes', label: 'xatoga ruxsat', onHero: true),
                      ],
                    ),
                    const SizedBox(height: 18),
                    HeroButton(
                      label: current != null ? 'Imtihonni davom ettirish' : 'Imtihonni boshlash',
                      loading: _busy,
                      onPressed: _start,
                    ),
                  ],
                ),
              ),
              if (current != null)
                AppCard(
                  color: AppColors.warningSoft,
                  child: Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded, color: AppColors.warningText),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          'Soat ${_time(current['started_at'] as String?)} da boshlangan. Vaqt hisoblanishda davom etmoqda.',
                          style: AppText.bodySm.c(AppColors.ink),
                        ),
                      ),
                    ],
                  ),
                ),
              const SectionHeader('Qoidalar', top: AppSpace.sm, bottom: 0),
              ListGroup(
                children: [
                  const ListRow(icon: Icons.shuffle_rounded, label: 'Savollar barcha biletlardan tasodifiy tanlanadi'),
                  ListRow(icon: Icons.verified_outlined, label: 'Oʻtish uchun kamida ${count - mistakes} ta toʻgʻri javob kerak'),
                  const ListRow(icon: Icons.lock_outline_rounded, label: 'Har bir savolga birinchi javobingiz yakuniy'),
                  const ListRow(icon: Icons.help_outline_rounded, label: 'Javob berilmagan savol xato hisoblanadi'),
                  const ListRow(icon: Icons.insights_outlined, label: 'Natija va xatolar tahlili yakunlagach darrov chiqadi'),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
