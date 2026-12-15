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

  Future<List<dynamic>> _load() =>
      Future.wait([Api.instance.get('/config/'), Api.instance.get('/exams/')]);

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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sizda tugallanmagan imtihon bor — davom ettiryapsiz.')),
        );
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
          return Column(children: [
            Expanded(
              child: ListView(
                padding: AppSpace.screenPadding,
                children: [
                  Text('Haqiqiy imtihon sharoitida oʻzingizni sinang', style: AppText.h2),
                  const SizedBox(height: AppSpace.xs),
                  Text('Natija va xatolar tahlili yakunlagach darrov chiqadi.', style: AppText.bodySm.c(AppColors.ink3)),
                  const SizedBox(height: AppSpace.xl),
                  if (current != null) ...[
                    Appear(
                      child: AppCard(
                        color: AppColors.warningSoft,
                        borderColor: AppColors.warning.withValues(alpha: .5),
                        child: Row(children: [
                          Icon(Icons.hourglass_top_rounded, color: AppColors.warningText),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Tugallanmagan imtihon bor', style: AppText.h3),
                              const SizedBox(height: 2),
                              Text(
                                'Soat ${_time(current['started_at'] as String?)} da boshlangan. Vaqt hisoblanishda davom etmoqda.',
                                style: AppText.bodySm.c(AppColors.ink2),
                              ),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.xl, horizontal: AppSpace.lg),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      FigureTile(value: '$count', label: 'savol'),
                      FigureTile(value: '$minutes', label: 'daqiqa'),
                      FigureTile(value: '$mistakes', label: 'xato'),
                    ]),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  const SectionHeader('Qoidalar'),
                  _Rule(icon: Icons.shuffle_rounded, text: 'Savollar barcha biletlardan tasodifiy tanlanadi.'),
                  _Rule(icon: Icons.verified_outlined, text: 'Oʻtish uchun kamida ${count - mistakes} ta toʻgʻri javob kerak.'),
                  const _Rule(icon: Icons.lock_outline_rounded, text: 'Har bir savolga birinchi javobingiz yakuniy.'),
                  const _Rule(icon: Icons.help_outline_rounded, text: 'Javob berilmagan savol xato hisoblanadi.'),
                ],
              ),
            ),
            StickyActionBar(
              child: AppButton(
                label: current != null ? 'Imtihonni davom ettirish' : 'Imtihonni boshlash',
                icon: current != null ? Icons.play_arrow_rounded : Icons.flag_outlined,
                loading: _busy,
                onPressed: _start,
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon: icon, color: AppColors.ink2, background: AppColors.surface2, size: 36),
          const SizedBox(width: AppSpace.md),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: AppSpace.sm), child: Text(text, style: AppText.bodyMd))),
        ]),
      );
}
