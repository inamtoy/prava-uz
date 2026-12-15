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

    final expired = result['status'] == 'expired';
    return Scaffold(
      appBar: AppBar(title: Text(isExam ? 'Imtihon natijasi' : (isMistakes ? 'Xatolar ustida ishlash' : 'Mashq natijasi'))),
      body: Stack(children: [
        ScreenList(children: [
          _Hero(result: result),
          if (expired)
            AppCard(
              color: AppColors.warningSoft,
              child: Row(children: [
                Icon(Icons.timer_off_outlined, color: AppColors.warningText),
                const SizedBox(width: AppSpace.md),
                Expanded(child: Text('Vaqt tugagani uchun avtomatik yakunlandi', style: AppText.bodySm.c(AppColors.ink))),
              ]),
            ),
          if (mistakes.isEmpty)
            AppCard(
              child: Row(children: [
                IconTile(icon: Icons.verified_outlined, color: AppColors.success, background: AppColors.successSoft),
                const SizedBox(width: AppSpace.md),
                Expanded(child: Text('Xatolar yoʻq — barakalla!', style: AppText.h3)),
              ]),
            )
          else ...[
            SectionHeader('Xatolar tahlili (${mistakes.length})', top: AppSpace.sm),
            for (final m in mistakes) _MistakeCard(m: m),
          ],
        ]),
        if (celebrate) const Positioned.fill(child: IgnorePointer(child: Confetti())),
      ]),
      // Yagona asosiy tugma: xato bo'lsa — xatolarni mashq qilish, bo'lmasa — bosh sahifa
      bottomNavigationBar: StickyActionBar(
        child: mistakes.isEmpty
            ? AppButton(label: 'Bosh sahifaga', icon: Icons.home_outlined, onPressed: _home)
            : Row(children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _home,
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(52, 52), side: BorderSide(color: AppColors.line)),
                    child: const Tooltip(message: 'Bosh sahifaga', child: Icon(Icons.home_outlined)),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: AppButton(
                    label: 'Xatolarni mashq qilish',
                    icon: Icons.replay_outlined,
                    loading: _busy,
                    onPressed: _practiceMistakes,
                  ),
                ),
              ]),
      ),
    );
  }
}

/// Hero: ball katta raqamda, holat (o'tdi/o'tmadi) — ikon + so'z bilan, ostida to'g'ri / xato / vaqt.
class _Hero extends StatelessWidget {
  const _Hero({required this.result});
  final Map result;

  @override
  Widget build(BuildContext context) {
    final isExam = result['mode'] == 'exam';
    final isMistakes = result['mode'] == 'mistakes';
    final passed = result['is_passed'] == true;
    final total = result['total_questions'] as int;
    final score = result['score'] as int;
    final wrong = (result['mistakes_count'] as int?) ?? (total - score);
    final label = isExam
        ? 'Imtihon'
        : (result['topic'] != null ? '${result['topic']}' : (isMistakes ? 'Xatolar ustida ishlash' : 'Mashq'));

    return HeroPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(right: 80),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: HeroPanel.sub),
            Semantics(
              label: '$total tadan $score ta toʻgʻri, ${result['percent']} foiz',
              excludeSemantics: true,
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$score', style: HeroPanel.number),
                TextSpan(text: ' / $total', style: AppText.numMd.c(AppColors.onPrimaryMuted)),
              ])),
            ),
            Text('${result['percent']}% toʻgʻri', style: HeroPanel.sub),
          ]),
        ),
        if (isExam) ...[const SizedBox(height: AppSpace.md), _VerdictPill(passed: passed)],
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: FigureTile(value: '$score', label: 'toʻgʻri', onHero: true)),
          const SizedBox(width: AppSpace.sm),
          Expanded(child: FigureTile(value: '$wrong', label: 'xato', onHero: true)),
          const SizedBox(width: AppSpace.sm),
          Expanded(child: FigureTile(value: formatSeconds(result['elapsed_seconds'] as int), label: 'vaqt', onHero: true)),
        ]),
      ]),
    );
  }
}

/// O'tdi / o'tmadi: oq yorliq, rangli ikon va so'z (faqat rangga tayanmaydi).
class _VerdictPill extends StatelessWidget {
  const _VerdictPill({required this.passed});
  final bool passed;

  @override
  Widget build(BuildContext context) {
    // Oq yorliq ikkala mavzuda bir xil — ranglar ham yorug' mavzudagi (oq fonda kontrast ≥ 4.5)
    final color = passed ? AppColors.signSuccess : AppColors.signDanger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
      decoration: BoxDecoration(color: AppColors.signWhite, borderRadius: AppRadius.rFull),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(passed ? Icons.check_circle_rounded : Icons.cancel_rounded, color: color, size: AppIcon.sm),
        const SizedBox(width: AppSpace.sm),
        Flexible(child: Text(passed ? 'Imtihondan oʻtdingiz' : 'Imtihondan oʻtmadingiz', style: AppText.button.copyWith(fontSize: 14, color: color))),
      ]),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.m});
  final Map m;

  Widget _answer({required Verdict verdict, required String label, required String text}) {
    final ok = verdict == Verdict.ok;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpace.sm),
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(color: ok ? AppColors.successSoft : AppColors.dangerSoft, borderRadius: AppRadius.rButton),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        VerdictIcon(verdict),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: AppText.caption.copyWith(color: ok ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(text, style: AppText.bodyMd),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final explanation = (m['explanation'] as String?) ?? '';
    final image = m['image'] as String?;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (image != null)
          ColoredBox(
            color: AppColors.surface2,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .4),
              child: Image.network(
                image,
                fit: BoxFit.contain,
                width: double.infinity,
                frameBuilder: (c, child, frame, sync) =>
                    frame == null && !sync ? const AspectRatio(aspectRatio: 4 / 3, child: Skeleton(radius: 0)) : child,
                errorBuilder: (c, e, s) => const SizedBox.shrink(),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.cardPad),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppBadge('${m['order']}-savol', color: AppColors.ink2, background: AppColors.surface2),
            const SizedBox(height: AppSpace.sm),
            Text(m['text'] as String, style: AppText.question),
            _answer(verdict: Verdict.bad, label: 'Siz tanlagan', text: (m['selected_answer'] as String?) ?? 'Javob berilmagan'),
            _answer(verdict: Verdict.ok, label: 'Toʻgʻri javob', text: (m['correct_answer'] as String?) ?? '—'),
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: AppSpace.md),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.lightbulb_outline_rounded, size: AppIcon.sm, color: AppColors.ink3),
                const SizedBox(width: AppSpace.sm),
                Expanded(child: Text(explanation, style: AppText.bodySm.c(AppColors.ink2))),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}
