import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'quiz.dart';

/// Natija: ball, o'tdi/o'tmadi, vaqt va xatolar tahlili. Pastda — keyingi qadam (boshi berk ko'cha yo'q).
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.result});
  final Map result;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _busy = false;

  Map get result => widget.result;

  Future<void> _practiceMistakes() async {
    setState(() => _busy = true);
    try {
      final session = await Api.instance.post('/mistakes/');
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => QuizScreen(session: session)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _home() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final isExam = result['mode'] == 'exam';
    final isMistakes = result['mode'] == 'mistakes';
    final passed = result['is_passed'] == true;
    final mistakes = List<Map>.from(result['mistakes'] as List);
    final total = result['total_questions'] as int;
    final score = result['score'] as int;
    // Konfetti: imtihondan o'tganda yoki mashqda hammasi to'g'ri bo'lganda
    final celebrate = isExam ? passed : (total > 0 && score == total);

    return Scaffold(
      appBar: AppBar(title: Text(isExam ? 'Imtihon natijasi' : (isMistakes ? 'Xatolar ustida ishlash' : 'Mashq natijasi'))),
      body: Stack(children: [
        ListView(
          padding: AppSpace.screenPadding,
          children: [
            Appear(child: _Hero(result: result, celebrate: celebrate)),
            const SizedBox(height: AppSpace.xl),
            if (mistakes.isEmpty)
              Appear(
                delay: const Duration(milliseconds: 60),
                child: AppCard(
                  child: Row(children: [
                    IconTile(icon: Icons.verified_outlined, color: AppColors.success, background: AppColors.successSoft),
                    const SizedBox(width: AppSpace.md),
                    Expanded(child: Text('Xatolar yoʻq — barakalla!', style: AppText.h3)),
                  ]),
                ),
              )
            else ...[
              SectionHeader('Xatolar tahlili (${mistakes.length})'),
              Text(
                'Har bir xatoni koʻrib chiqing — keyingi safar shu savollar sizga oson tuyuladi.',
                style: AppText.bodySm.c(AppColors.ink3),
              ),
              const SizedBox(height: AppSpace.md),
              for (var i = 0; i < mistakes.length; i++) ...[
                Appear(delay: Duration(milliseconds: 40 * i.clamp(0, 6)), child: _MistakeCard(m: mistakes[i])),
                const SizedBox(height: AppSpace.md),
              ],
            ],
          ],
        ),
        if (celebrate) const Positioned.fill(child: Confetti()),
      ]),
      bottomNavigationBar: StickyActionBar(
        child: mistakes.isEmpty
            ? AppButton(label: 'Bosh sahifaga', icon: Icons.home_outlined, onPressed: _home)
            : Row(children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _home,
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(52, 52)),
                    child: const Tooltip(message: 'Bosh sahifaga', child: Icon(Icons.home_outlined)),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppButton(
                    label: 'Xatolarni mashq qilish',
                    icon: Icons.bolt_rounded,
                    loading: _busy,
                    onPressed: _practiceMistakes,
                  ),
                ),
              ]),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.result, required this.celebrate});
  final Map result;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final isExam = result['mode'] == 'exam';
    final isMistakes = result['mode'] == 'mistakes';
    final passed = result['is_passed'] == true;
    final total = result['total_questions'] as int;
    final score = result['score'] as int;
    final wrong = (result['mistakes_count'] as int?) ?? (total - score);
    final (fg, bg, icon) = !isExam
        ? (AppColors.primaryText, AppColors.primarySoft, celebrate ? Icons.emoji_events_outlined : Icons.insights_rounded)
        : passed
            ? (AppColors.success, AppColors.successSoft, Icons.verified_rounded)
            : (AppColors.danger, AppColors.dangerSoft, Icons.refresh_rounded);

    final String title = isExam
        ? (passed ? 'Imtihondan oʻtdingiz!' : 'Imtihondan oʻtmadingiz')
        : (result['topic'] != null ? '${result['topic']}' : (isMistakes ? 'Xatolar ustida ishlash' : 'Mashq'));

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.rLg),
      child: Column(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
          child: Icon(icon, color: fg, size: 30),
        ),
        const SizedBox(height: AppSpace.md),
        Text(title, style: AppText.h2.c(isExam ? fg : AppColors.ink), textAlign: TextAlign.center),
        if (celebrate && !isExam) ...[
          const SizedBox(height: AppSpace.xs),
          Text('Hammasi toʻgʻri — barakalla!', style: AppText.bodyMd.c(AppColors.ink2)),
        ],
        if (isExam && !passed) ...[
          const SizedBox(height: AppSpace.xs),
          Text(
            'Xatolarni tahlil qiling va yana urinib koʻring.',
            style: AppText.bodySm.c(AppColors.ink2),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: AppSpace.lg),
        Text('$score / $total', style: AppText.display),
        const SizedBox(height: AppSpace.xs),
        AppBadge('${result['percent']}%', color: fg, background: AppColors.surface),
        const SizedBox(height: AppSpace.lg),
        Row(children: [
          Expanded(child: _Metric(icon: Icons.check_rounded, value: '$score', label: 'toʻgʻri', color: AppColors.success)),
          const SizedBox(width: AppSpace.sm),
          Expanded(child: _Metric(icon: Icons.close_rounded, value: '$wrong', label: 'xato', color: AppColors.danger)),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: _Metric(
              icon: Icons.schedule_rounded,
              value: formatSeconds(result['elapsed_seconds'] as int),
              label: 'vaqt',
              color: AppColors.ink2,
            ),
          ),
        ]),
        if (result['status'] == 'expired') ...[
          const SizedBox(height: AppSpace.md),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.timer_off_outlined, size: AppIcon.xs, color: AppColors.warningText),
            const SizedBox(width: AppSpace.xs),
            Flexible(
              child: Text('Vaqt tugagani uchun avtomatik yakunlandi', style: AppText.caption.c(AppColors.warningText)),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value, required this.label, required this.color});
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md, horizontal: AppSpace.sm),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.rMd),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: AppIcon.xs, color: color),
            const SizedBox(width: AppSpace.xs),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.numSm))),
          ]),
          Text(label, style: AppText.caption.c(AppColors.ink3)),
        ]),
      );
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.m});
  final Map m;

  Widget _answer({required IconData icon, required String label, required String text, required Color color, required Color bg}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: AppSpace.sm),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(color: bg, borderRadius: AppRadius.rSm),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: AppIcon.sm, color: color),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(text, style: AppText.bodyMd),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final explanation = (m['explanation'] as String?) ?? '';
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppBadge('${m['order']}-savol', color: AppColors.ink2, background: AppColors.surface2),
        const SizedBox(height: AppSpace.md),
        if (m['image'] != null) ...[
          ClipRRect(borderRadius: AppRadius.rSm, child: Image.network(m['image'] as String)),
          const SizedBox(height: AppSpace.md),
        ],
        Text(m['text'] as String, style: AppText.h3),
        _answer(
          icon: Icons.cancel_rounded,
          label: 'Siz tanlagan',
          text: (m['selected_answer'] as String?) ?? 'Javob berilmagan',
          color: AppColors.danger,
          bg: AppColors.dangerSoft,
        ),
        _answer(
          icon: Icons.check_circle_rounded,
          label: 'Toʻgʻri javob',
          text: (m['correct_answer'] as String?) ?? '—',
          color: AppColors.success,
          bg: AppColors.successSoft,
        ),
        if (explanation.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lightbulb_outline_rounded, size: AppIcon.sm, color: AppColors.ink3),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(explanation, style: AppText.bodySm.c(AppColors.ink2))),
          ]),
        ],
      ]),
    );
  }
}
