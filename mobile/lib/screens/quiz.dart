import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/question_actions.dart';
import '../widgets/ui.dart';
import 'result.dart';

/// Mashq va imtihon uchun umumiy test ekrani.
/// Imtihonda: taymer (serverdagi time_left dan), "Yakunlash" tasdiqlash oynasi, 0 da avtomatik yakunlash.
/// Javob bosilganda darrov to'g'ri/xato ko'rsatiladi; birinchi javob yakuniy (server ham qayta yozmaydi).
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.session});
  final Map session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final int _id = widget.session['id'] as int;
  late final bool _isExam = widget.session['mode'] == 'exam';
  late final List<Map<String, dynamic>> _items =
      (widget.session['items'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  late int _index = _items.indexWhere((i) => i['answered'] != true).clamp(0, _items.length - 1);
  int? _sending; // javobi yuborilayotgan savol
  int _timeLeft = 0;
  Timer? _timer;
  bool _finishing = false;
  int _shake = 0; // xato javobda karta silkinadi
  final _navScroll = ScrollController();
  final _bodyScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (_isExam) {
      _timeLeft = (widget.session['time_left'] as int?) ?? 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _timeLeft = (_timeLeft - 1).clamp(0, 1 << 30));
        if (_timeLeft == 0) _finish(auto: true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _navScroll.dispose();
    _bodyScroll.dispose();
    super.dispose();
  }

  int get _answered => _items.where((i) => i['answered'] == true).length;
  int get _correct => _items.where((i) => i['is_correct'] == true).length;

  void _go(int i) {
    if (i < 0 || i >= _items.length) return;
    setState(() => _index = i);
    if (_navScroll.hasClients) {
      _navScroll.animateTo(
        (i * 48.0 - 120).clamp(0, _navScroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  /// Javobdan keyin izoh ko'rinmay qolsa (kichik ekran, rasm) — unga yumshoq aylantiramiz.
  void _revealFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_bodyScroll.hasClients) return;
      final max = _bodyScroll.position.maxScrollExtent;
      if (max <= _bodyScroll.offset) return;
      _bodyScroll.animateTo(max, duration: AppMotion.slow, curve: AppMotion.curve);
    });
  }

  Future<void> _answer(Map<String, dynamic> item, int answerId) async {
    if (item['answered'] == true || _sending != null || _finishing) return;
    setState(() => _sending = item['question_id'] as int);
    try {
      final r = await Api.instance.post('/sessions/$_id/answer/', {
        'question_id': item['question_id'],
        'answer_id': answerId,
      });
      setState(() {
        item
          ..['answered'] = true
          ..['is_correct'] = r['is_correct']
          ..['selected_answer_id'] = r['selected_answer_id']
          ..['correct_answer_id'] = r['correct_answer_id']
          ..['explanation'] = r['explanation'];
        if (r['time_left'] is int) _timeLeft = r['time_left'] as int;
        if (r['is_correct'] != true) _shake++;
      });
      answerHaptic(r['is_correct'] == true);
      _revealFeedback();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.expired) {
        await _openResult();
        return;
      }
      showError(context, e);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  Future<void> _finish({bool auto = false}) async {
    if (_finishing) return;
    if (!auto) {
      final unanswered = _items.length - _answered;
      final ok = await showConfirmSheet(
        context,
        title: _isExam ? 'Imtihonni yakunlaysizmi?' : 'Mashqni yakunlaysizmi?',
        message: unanswered > 0
            ? 'Javob berilmagan savollar: $unanswered ta.${_isExam ? ' Ular xato hisoblanadi.' : ''}'
            : 'Barcha savollarga javob berdingiz.',
        content: FigureRow(children: [
          FigureTile(value: '$_answered', label: 'javob berildi'),
          FigureTile(value: '$_correct', label: 'toʻgʻri', color: AppColors.success),
          FigureTile(value: '$unanswered', label: 'javobsiz', color: unanswered > 0 ? AppColors.warningText : AppColors.ink3),
        ]),
        confirmLabel: 'Yakunlash',
        cancelLabel: 'Davom etish',
      );
      if (!ok) return;
    }
    _finishing = true;
    _timer?.cancel();
    try {
      final result = await Api.instance.post('/sessions/$_id/finish/');
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ResultScreen(result: result)));
    } catch (e) {
      _finishing = false;
      if (mounted) showError(context, e);
    }
  }

  Future<void> _openResult() async {
    _finishing = true;
    _timer?.cancel();
    try {
      final result = await Api.instance.get('/sessions/$_id/result/');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Imtihon vaqti tugadi.')));
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ResultScreen(result: result)));
    } catch (e) {
      _finishing = false;
      if (mounted) showError(context, e);
    }
  }

  Future<bool> _confirmLeave() async {
    if (!_isExam) return true;
    return showConfirmSheet(
      context,
      title: 'Imtihondan chiqasizmi?',
      message: 'Vaqt toʻxtamaydi. Imtihonni keyin “Imtihon” boʻlimidan davom ettirishingiz mumkin.',
      confirmLabel: 'Chiqish',
      cancelLabel: 'Qolish',
      destructive: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _items[_index];
    return PopScope(
      canPop: !_isExam,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        // Juda katta tizim shriftida ham yuqori panel sig'adi (1.5× gacha kattalashadi, taymer kerak bo'lsa siqiladi)
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight + 4),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: AppBar(
              title: Row(children: [
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('${_index + 1} / ${_items.length}', style: AppText.numSm)),
                ),
                const SizedBox(width: AppSpace.md),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _isExam
                          ? _TimerPill(seconds: _timeLeft)
                          : Semantics(
                              label: '$_answered tadan $_correct ta toʻgʻri',
                              child: AppBadge('$_correct / $_answered', color: AppColors.success, icon: Icons.check_rounded),
                            ),
                    ),
                  ),
                ),
              ]),
              actions: [
                TextButton(onPressed: _finishing ? null : () => _finish(), child: const Text('Yakunlash')),
                const SizedBox(width: AppSpace.xs),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: AppProgressBar(value: _answered / _items.length, height: 4),
              ),
            ),
          ),
        ),
        body: Column(children: [
          _NavMap(items: _items, current: _index, controller: _navScroll, onTap: _go),
          Expanded(
            child: ListView(
              key: ValueKey(_index),
              controller: _bodyScroll,
              padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
              children: [
                Shake(
                  trigger: _shake,
                  child: _QuestionCard(
                    item: item,
                    sending: _sending == item['question_id'],
                    onAnswer: (id) => _answer(item, id),
                  ),
                ),
              ],
            ),
          ),
          _BottomBar(
            canPrev: _index > 0,
            isLast: _index == _items.length - 1,
            answered: item['answered'] == true,
            isExam: _isExam,
            onPrev: () => _go(_index - 1),
            onNext: () => _go(_index + 1),
            onFinish: () => _finish(),
          ),
        ]),
      ),
    );
  }
}

/// Taymer: 5 daqiqadan kam — ogohlantirish, 1 daqiqadan kam — qizil va yumshoq "puls".
class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final critical = seconds <= 60;
    final warn = seconds <= 300;
    final (fg, bg) = critical
        ? (AppColors.danger, AppColors.dangerSoft)
        : warn
            ? (AppColors.warningText, AppColors.warningSoft)
            : (AppColors.ink, AppColors.surface2);
    return AnimatedScale(
      scale: critical && seconds.isEven && AppSettings.motionOn(context) ? 1.06 : 1,
      duration: AppMotion.normal,
      curve: AppMotion.curve,
      child: AnimatedContainer(
        duration: AppMotion.normal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs + 2),
        decoration: BoxDecoration(color: bg, borderRadius: AppRadius.rFull),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(critical ? Icons.alarm_rounded : Icons.timer_outlined, color: fg, size: AppIcon.sm),
          const SizedBox(width: AppSpace.xs),
          Text(formatSeconds(seconds), style: AppText.numSm.c(fg)),
        ]),
      ),
    );
  }
}

class _NavMap extends StatelessWidget {
  const _NavMap({required this.items, required this.current, required this.controller, required this.onTap});
  final List<Map<String, dynamic>> items;
  final int current;
  final ScrollController controller;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 60,
        child: ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen, vertical: AppSpace.sm),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: AppSpace.sm),
          itemBuilder: (context, i) {
            final it = items[i];
            final answered = it['answered'] == true;
            final isCurrent = i == current;
            final ok = it['is_correct'] == true;
            // To'g'ri/xato faqat rang bilan emas: katak burchagida kichik ikon
            final (bg, fg) = answered
                ? (ok ? (AppColors.successSoft, AppColors.success) : (AppColors.dangerSoft, AppColors.danger))
                : (isCurrent ? (AppColors.primarySoft, AppColors.primaryText) : (AppColors.surface, AppColors.ink2));
            return Semantics(
              button: true,
              selected: isCurrent,
              label: '${i + 1}-savol${answered ? (ok ? ', toʻgʻri' : ', xato') : ''}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => onTap(i),
                borderRadius: AppRadius.rMd,
                child: Container(
                  width: 44,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: AppRadius.rMd,
                    border: isCurrent ? Border.all(color: AppColors.primary, width: 2) : null,
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Text('${i + 1}', style: AppText.numXs.c(fg)),
                    if (answered)
                      Positioned(
                        right: 3,
                        top: 3,
                        child: Icon(ok ? Icons.check_rounded : Icons.close_rounded, size: 12, color: fg),
                      ),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.item, required this.sending, required this.onAnswer});
  final Map<String, dynamic> item;
  final bool sending;
  final ValueChanged<int> onAnswer;

  void _zoom(BuildContext context, String url) => showDialog<void>(
        context: context,
        barrierColor: AppColors.scrimStrong,
        builder: (ctx) => GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: InteractiveViewer(maxScale: 4, child: Center(child: Image.network(url))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final answered = item['answered'] == true;
    final selected = item['selected_answer_id'];
    final correct = item['correct_answer_id'];
    final answers = item['answers'] as List;
    final explanation = (item['explanation'] as String?) ?? '';
    final isOk = item['is_correct'] == true;
    final image = item['image'] as String?;
    // Rasm katta, lekin ekranning yarmidan oshmaydi — variantlar ham ko'rinib tursin
    final maxImage = MediaQuery.sizeOf(context).height * .5;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (image != null)
            Semantics(
              button: true,
              label: 'Rasmni kattalashtirish',
              child: GestureDetector(
                onTap: () => _zoom(context, image),
                child: ColoredBox(
                  color: AppColors.surface2,
                  child: Stack(children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxImage),
                      child: Image.network(
                        image,
                        fit: BoxFit.contain, // to'liq ko'rinadi, kesilmaydi
                        width: double.infinity,
                        // Birinchi kadr kelguncha joy band qilinadi — rasm chiqqanda variantlar sakramaydi
                        frameBuilder: (c, child, frame, sync) =>
                            frame == null && !sync ? const AspectRatio(aspectRatio: 4 / 3, child: Skeleton(radius: 0)) : child,
                        errorBuilder: (c, e, s) => SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.broken_image_outlined, color: AppColors.ink4),
                            const SizedBox(height: AppSpace.xs),
                            Text('Rasm yuklanmadi', style: AppText.bodySm.c(AppColors.ink3)),
                          ]),
                        ),
                      ),
                    ),
                    Positioned(
                      right: AppSpace.sm,
                      bottom: AppSpace.sm,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpace.xs + 2),
                        decoration: BoxDecoration(color: AppColors.scrim, borderRadius: AppRadius.rSm),
                        child: const Icon(Icons.zoom_in_rounded, color: AppColors.onPrimary, size: AppIcon.sm),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.cardPad, AppSpace.cardPad, AppSpace.cardPad, 0),
            child: Text(item['text'] as String, style: AppText.question),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.xs),
              child: QuestionActions(key: ValueKey(item['question_id']), item: item),
            ),
          ),
        ]),
      ),
      const SizedBox(height: AppSpace.gap),
      for (var n = 0; n < answers.length; n++) ...[
        _AnswerButton(
          number: n + 1,
          text: answers[n]['text'] as String,
          state: !answered
              ? _AnswerState.idle
              : answers[n]['id'] == correct
                  ? _AnswerState.correct
                  : (answers[n]['id'] == selected ? _AnswerState.wrong : _AnswerState.dim),
          onTap: answered || sending ? null : () => onAnswer(answers[n]['id'] as int),
        ),
        const SizedBox(height: AppSpace.sm),
      ],
      if (sending) const Padding(padding: EdgeInsets.only(top: AppSpace.xs), child: AppProgressBar(value: 1, height: 4)),
      if (answered) ...[
        const SizedBox(height: AppSpace.xs),
        Appear(
          child: Container(
            padding: const EdgeInsets.all(AppSpace.cardPad),
            decoration: BoxDecoration(
              color: isOk ? AppColors.successSoft : AppColors.dangerSoft,
              borderRadius: AppRadius.rCard,
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              VerdictIcon(isOk ? Verdict.ok : Verdict.bad, size: AppIcon.md),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(isOk ? 'Toʻgʻri!' : 'Notoʻgʻri', style: AppText.h3.c(isOk ? AppColors.success : AppColors.danger)),
                  if (explanation.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(explanation, style: AppText.bodyMd.c(AppColors.ink2)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ],
    ]);
  }
}

enum _AnswerState { idle, correct, wrong, dim }

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({required this.number, required this.text, required this.state, this.onTap});
  final int number;
  final String text;
  final _AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, border, badgeBg, badgeFg) = switch (state) {
      _AnswerState.correct => (AppColors.successSoft, AppColors.success, AppColors.success, AppColors.onPrimary),
      _AnswerState.wrong => (AppColors.dangerSoft, AppColors.danger, AppColors.danger, AppColors.onPrimary),
      _AnswerState.dim => (AppColors.surface, AppColors.surface, AppColors.surface2, AppColors.ink3),
      _AnswerState.idle => (AppColors.surface, AppColors.line, AppColors.surface2, AppColors.ink2),
    };
    final strong = state == _AnswerState.correct || state == _AnswerState.wrong;
    // To'g'ri javob belgilanganda tugma bir marta "chaqnaydi" (kattalashib qaytadi)
    final pop = state == _AnswerState.correct && AppSettings.motionOn(context) ? 1.0 : 0.0;
    return AnimatedOpacity(
      opacity: state == _AnswerState.dim ? .55 : 1,
      duration: AppMotion.normal,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: pop, end: pop),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        builder: (context, t, child) => Transform.scale(scale: 1 + .03 * math.sin(math.pi * t), child: child),
        child: Pressable(
          enabled: onTap != null,
          scale: .985,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.rButton,
              side: BorderSide(color: border, width: strong ? 2 : 1),
            ),
            child: InkWell(
              borderRadius: AppRadius.rButton,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.md),
                  child: Row(children: [
                    AnimatedContainer(
                      duration: AppMotion.fast,
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: badgeBg, borderRadius: AppRadius.rSm),
                      child: strong
                          ? Icon(state == _AnswerState.correct ? Icons.check_rounded : Icons.close_rounded, color: badgeFg, size: AppIcon.sm)
                          : Text('F$number', style: AppText.numXs.c(badgeFg)),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(text, style: AppText.bodyMd),
                        // Holat so'z bilan ham aytiladi (faqat rangga tayanmaydi)
                        if (strong)
                          Text(
                            state == _AnswerState.correct ? 'Toʻgʻri javob' : 'Siz tanlagan javob',
                            style: AppText.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: state == _AnswerState.correct ? AppColors.success : AppColors.danger,
                            ),
                          ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.canPrev,
    required this.isLast,
    required this.answered,
    required this.isExam,
    required this.onPrev,
    required this.onNext,
    required this.onFinish,
  });
  final bool canPrev, isLast, answered, isExam;
  final VoidCallback onPrev, onNext, onFinish;

  @override
  Widget build(BuildContext context) => StickyActionBar(
        child: Row(children: [
          SizedBox(
            width: 52,
            height: 52,
            child: OutlinedButton(
              onPressed: canPrev ? onPrev : null,
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(52, 52), side: BorderSide(color: AppColors.line)),
              child: const Tooltip(message: 'Oldingi savol', child: Icon(Icons.arrow_back_rounded)),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: isLast
                ? AppButton(
                    label: isExam ? 'Yakunlash' : 'Natijani koʻrish',
                    icon: Icons.flag_outlined,
                    onPressed: onFinish,
                  )
                : AppButton(
                    label: !isExam && answered ? 'Keyingi savol' : 'Keyingi',
                    icon: Icons.arrow_forward_rounded,
                    iconAfter: true,
                    onPressed: onNext,
                  ),
          ),
        ]),
      );
}
