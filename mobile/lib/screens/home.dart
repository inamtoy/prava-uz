import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'quiz.dart';

/// Bosh ekran: davom ettirish, kunlik maqsad, seriya, "Xatolarim" va bo'limlar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenTab});

  /// HomeShell'dagi tabni ochish: 1 — Biletlar, 2 — Imtihon, 3 — Reyting, 4 — Profil.
  final ValueChanged<int> onOpenTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<dynamic> _future = Api.instance.get('/home/');
  bool _busy = false;

  void _reload() => setState(() {
    _future = Api.instance.get('/home/');
  });

  Future<void> _openSession(Future<dynamic> Function() request) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final session = await request();
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => QuizScreen(session: session)));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _reload();
      }
    }
  }

  Future<void> _resume(Map current) => _openSession(
    () => current['mode'] == 'exam'
        ? Api.instance.post('/exams/') // ochiq imtihonni davom ettiradi
        : Api.instance.get('/sessions/${current['id']}/'),
  );

  Future<void> _pickGoal(int goal, List<int> choices) async {
    final picked = await showAppSheet<int>(
      context,
      title: 'Kunlik maqsad',
      message: 'Har kuni nechta savol yechmoqchisiz? Keyin istalgan vaqt oʻzgartirasiz.',
      builder: (ctx) => Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final c in choices)
            ChoiceChip(
              label: Text('$c ta'),
              selected: c == goal,
              onSelected: (_) => Navigator.pop(ctx, c),
              labelStyle: AppText.button.c(c == goal ? AppColors.primaryText : AppColors.ink),
              side: BorderSide(color: c == goal ? AppColors.primary : AppColors.lineStrong),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
            ),
        ],
      ),
    );
    if (picked == null || picked == goal) return;
    try {
      await Api.instance.post('/me/goal/', {'daily_goal': picked});
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<dynamic>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const SkeletonPage(cards: 3);
            if (snap.hasError) {
              final e = snap.error;
              if (e is ApiException && e.unauthorized) {
                WidgetsBinding.instance.addPostFrameCallback((_) => showError(context, e));
              }
              return ErrorState(error: e, onRetry: _reload);
            }
            final data = Map<String, dynamic>.from(snap.data as Map);
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: HomeDashboard(
                data: data,
                userName: _userName(),
                busy: _busy,
                onResume: _resume,
                onMistakes: () => _openSession(() => Api.instance.post('/mistakes/')),
                onGoal: () => _pickGoal(data['daily']['goal'] as int, List<int>.from(data['goal_choices'] as List)),
                onOpenTab: widget.onOpenTab,
              ),
            );
          },
        ),
      ),
    );
  }

  String _userName() {
    final u = Api.instance.user ?? const {};
    final first = u['first_name'] as String?;
    return (first != null && first.isNotEmpty) ? first : (u['username'] as String? ?? '');
  }
}

/// Bosh ekran tarkibi — faqat ma'lumotdan chiziladi (testlash uchun alohida).
/// Yangi foydalanuvchi: "3 qadam" kartasi. Faol foydalanuvchi: maqsad, tayyorgarlik, xatolar, seriya.
class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.data,
    required this.userName,
    required this.onResume,
    required this.onMistakes,
    required this.onGoal,
    required this.onOpenTab,
    this.busy = false,
  });

  final Map<String, dynamic> data;
  final String userName;
  final bool busy;
  final ValueChanged<Map> onResume;
  final VoidCallback onMistakes;
  final VoidCallback onGoal;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final daily = Map<String, dynamic>.from(data['daily'] as Map);
    final current = data['current'] as Map?;
    final mistakes = data['mistakes_count'] as int;
    final overall = Map<String, dynamic>.from(data['overall'] as Map);
    final streak = daily['streak'] as int;
    final solved = overall['solved'] as int;
    final reached = daily['reached'] == true;
    final isNew = solved == 0 && streak == 0;
    final showSteps = !(solved > 0 && (reached || streak > 0));

    final subtitle = isNew
        ? 'Imtihonga tayyorgarlikni bugun boshlaymiz.'
        : (streak > 0 ? '$streak kunlik seriyani davom ettiring.' : 'Bugungi mashqqa tayyormisiz?');

    final children = <Widget>[
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(userName.isEmpty ? 'Salom!' : 'Salom, $userName!', style: AppText.h1),
                const SizedBox(height: AppSpace.xs),
                Text(subtitle, style: AppText.bodySm.c(AppColors.ink3)),
              ],
            ),
          ),
          const Logo(size: 36),
        ],
      ),
      const SizedBox(height: AppSpace.xl),
      if (current != null) ...[
        _ResumeCard(current: current, onTap: busy ? null : () => onResume(current)),
        const SizedBox(height: AppSpace.md),
      ],
      if (showSteps) ...[
        _StartSteps(solved: solved, reached: reached || streak > 0, onStart: () => onOpenTab(1)),
        const SizedBox(height: AppSpace.md),
      ],
      _GoalCard(daily: daily, onGoal: onGoal, onStart: showSteps || current != null ? null : () => onOpenTab(1)),
      const SizedBox(height: AppSpace.md),
      if (!isNew) ...[
        _Overall(percent: overall['percent'] as int, solved: solved, total: overall['total'] as int),
        const SizedBox(height: AppSpace.md),
        if (mistakes > 0) ...[
          _MistakesCard(count: mistakes, busy: busy, onStart: onMistakes),
          const SizedBox(height: AppSpace.md),
        ],
      ],
      _StreakCard(daily: daily),
      const SizedBox(height: AppSpace.md),
      _ExamCard(onOpen: () => onOpenTab(2)),
    ];

    return ListView(
      padding: AppSpace.screenPadding,
      children: [
        for (var i = 0; i < children.length; i++)
          children[i] is SizedBox ? children[i] : Appear(delay: Duration(milliseconds: 30 * i.clamp(0, 8)), child: children[i]),
      ],
    );
  }
}

/// Ko'k axborot belgisi uslubidagi panel: oq ichki hoshiya (ekranda bittadan ko'p emas).
class _SignPanel extends StatelessWidget {
  const _SignPanel({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    enabled: onTap != null,
    scale: .985,
    child: Material(
      color: AppColors.primary,
      borderRadius: AppRadius.rMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.rMd,
        child: Container(
          margin: const EdgeInsets.all(AppSpace.xs + 2),
          padding: const EdgeInsets.all(AppSpace.md + 2),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.signWhite, width: 2),
            borderRadius: AppRadius.rSm,
          ),
          child: child,
        ),
      ),
    ),
  );
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.current, required this.onTap});
  final Map current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isExam = current['mode'] == 'exam';
    final what = isExam
        ? 'Imtihon · ${((current['time_left'] as int? ?? 0) ~/ 60)} daqiqa qoldi'
        : (current['topic'] as String? ?? 'Xatolar ustida ishlash');
    final answered = current['answered_count'] as int? ?? 0;
    final total = current['total_questions'] as int? ?? 0;
    return _SignPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.signWhite, borderRadius: AppRadius.rSm),
                child: Icon(Icons.play_arrow_rounded, color: AppColors.primary, size: 30),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Davom ettirish', style: AppText.h2.c(AppColors.onPrimary)),
                    Text(
                      '$what · $answered / $total javob',
                      style: AppText.bodySm.c(AppColors.onPrimary.withValues(alpha: .85)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.onPrimary),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          AppProgressBar(
            value: total == 0 ? 0 : answered / total,
            height: 6,
            color: AppColors.signWhite,
            track: AppColors.onPrimary.withValues(alpha: .25),
          ),
        ],
      ),
    );
  }
}

/// Yangi foydalanuvchi uchun "3 qadam": birinchisi doim bajarilgan (goal gradient — 0% dan boshlanmaydi).
class _StartSteps extends StatelessWidget {
  const _StartSteps({required this.solved, required this.reached, required this.onStart});
  final int solved;
  final bool reached;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Hisob yaratildi', true),
      ('Birinchi biletni yeching', solved > 0),
      ('Kunlik maqsadni bajaring', reached),
    ];
    final done = steps.where((s) => s.$2).length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Tayyorgarlikni boshlang', style: AppText.h3)),
              AppBadge('$done / ${steps.length}', color: AppColors.success),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          AppProgressBar(value: done / steps.length, color: AppColors.success, height: 6),
          const SizedBox(height: AppSpace.md),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
              child: Row(
                children: [
                  Icon(
                    s.$2 ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: AppIcon.sm,
                    color: s.$2 ? AppColors.success : AppColors.ink4,
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                      s.$1,
                      style: s.$2
                          ? AppText.bodyMd.copyWith(color: AppColors.ink3, decoration: TextDecoration.lineThrough)
                          : AppText.bodyMd,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpace.md),
          AppButton(label: 'Biletni tanlash', icon: Icons.arrow_forward_rounded, iconAfter: true, onPressed: onStart),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.daily, required this.onGoal, this.onStart});
  final Map<String, dynamic> daily;
  final VoidCallback onGoal;

  /// `null` — CTA ko'rsatilmaydi (yuqorida "3 qadam" kartasi o'z tugmasi bilan turibdi).
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final goal = daily['goal'] as int;
    final today = daily['today'] as int;
    final reached = daily['reached'] == true;
    final left = daily['left'] as int;
    final ratio = goal == 0 ? 0.0 : today / goal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GoalRing(
                size: 96,
                stroke: 9,
                // Halqa hech qachon butunlay bo'sh ko'rinmaydi — kichik "boshlang'ich" qadam
                value: ratio == 0 ? .02 : ratio,
                color: reached ? AppColors.success : AppColors.primary,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$today', style: AppText.numLg),
                    Text('/ $goal', style: AppText.caption.c(AppColors.ink3)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kunlik maqsad', style: AppText.label.c(AppColors.ink3)),
                    const SizedBox(height: AppSpace.xs),
                    if (reached)
                      Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: AppColors.success, size: AppIcon.sm),
                          const SizedBox(width: AppSpace.xs),
                          Expanded(child: Text('Bajarildi!', style: AppText.h2.c(AppColors.success))),
                        ],
                      )
                    else
                      Text(
                        today == 0 ? 'Bugun birinchi savolni yeching' : 'Yana $left ta savol qoldi',
                        style: AppText.h3,
                      ),
                    const SizedBox(height: AppSpace.sm),
                    InkWell(
                      onTap: onGoal,
                      borderRadius: AppRadius.rFull,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.rFull,
                          border: Border.all(color: AppColors.lineStrong),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.tune_rounded, size: AppIcon.xs, color: AppColors.ink2),
                            const SizedBox(width: AppSpace.xs),
                            Flexible(
                              child: Text('Maqsad: $goal ta', style: AppText.label.c(AppColors.ink2), overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!reached && onStart != null) ...[
            const SizedBox(height: AppSpace.lg),
            AppButton(label: 'Mashqni boshlash', icon: Icons.play_arrow_rounded, onPressed: onStart),
          ],
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.daily});
  final Map<String, dynamic> daily;

  @override
  Widget build(BuildContext context) {
    final streak = daily['streak'] as int;
    final week = List<Map>.from(daily['week'] as List);
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              _Flame(on: streak > 0),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Seriya', style: AppText.label.c(AppColors.ink3)),
                    if (streak > 0)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$streak', style: AppText.numLg),
                            TextSpan(text: ' kun ketma-ket', style: AppText.bodyMd.c(AppColors.ink2)),
                          ],
                        ),
                      )
                    else
                      Text('Bugun maqsadni bajarib, seriyani boshlang', style: AppText.h3),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            children: [
              for (final w in week)
                Expanded(
                  child: Column(
                    children: [
                      _DayDot(day: w),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        w['label'] as String,
                        style: AppText.caption.copyWith(
                          color: w['is_today'] == true ? AppColors.primaryText : AppColors.ink3,
                          fontWeight: w['is_today'] == true ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day});
  final Map day;

  @override
  Widget build(BuildContext context) {
    final done = day['reached'] == true;
    final part = !done && (day['count'] as int) > 0;
    final isToday = day['is_today'] == true;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: done ? AppColors.success : (part ? AppColors.successSoft : AppColors.surface2),
        borderRadius: AppRadius.rSm,
        border: Border.all(
          color: isToday ? AppColors.primary : (done ? AppColors.success : AppColors.line),
          width: isToday ? 2 : 1,
        ),
      ),
      child: done ? const Icon(Icons.check_rounded, color: AppColors.onPrimary, size: AppIcon.sm) : null,
    );
  }
}

/// Seriya belgisi: faol bo'lsa yumshoq fonda "yonib turgan" olov.
class _Flame extends StatefulWidget {
  const _Flame({required this.on});
  final bool on;

  @override
  State<_Flame> createState() => _FlameState();
}

class _FlameState extends State<_Flame> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.on && AppSettings.motionOn(context) && !_c.isAnimating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(color: widget.on ? AppColors.dangerSoft : AppColors.surface2, borderRadius: AppRadius.rMd),
    child: ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.12).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Icon(
        widget.on ? Icons.local_fire_department_rounded : Icons.local_fire_department_outlined,
        size: 28,
        color: widget.on ? AppColors.danger : AppColors.ink4,
      ),
    ),
  );
}

class _MistakesCard extends StatelessWidget {
  const _MistakesCard({required this.count, required this.busy, required this.onStart});
  final int count;
  final bool busy;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconTile(icon: Icons.replay_rounded, color: AppColors.danger, background: AppColors.dangerSoft, size: 48),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Xatolarim', style: AppText.label.c(AppColors.ink3)),
                  Text('$count ta savol', style: AppText.numMd),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'Har birini 2 marta ketma-ket toʻgʻri yeching — roʻyxatdan chiqadi.',
          style: AppText.bodySm.c(AppColors.ink3),
        ),
        const SizedBox(height: AppSpace.md),
        AppButton(
          label: 'Xatolar ustida ishlash',
          kind: ButtonKind.secondary,
          icon: Icons.bolt_rounded,
          loading: busy,
          onPressed: onStart,
        ),
      ],
    ),
  );
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onOpen,
    child: Row(
      children: [
        IconTile(icon: Icons.timer_outlined, color: AppColors.violet, background: AppColors.violetSoft, size: 48),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Imtihonni sinab koʻring', style: AppText.h3),
              const SizedBox(height: 2),
              Text('Haqiqiy sharoit: taymer va tasodifiy savollar', style: AppText.bodySm.c(AppColors.ink3)),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: AppColors.ink4),
      ],
    ),
  );
}

class _Overall extends StatelessWidget {
  const _Overall({required this.percent, required this.solved, required this.total});
  final int percent, solved, total;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text('Imtihonga tayyorgarlik', style: AppText.label.c(AppColors.ink3))),
            Text('$percent%', style: AppText.numMd),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppProgressBar(value: percent == 0 ? .02 : percent / 100, color: percent >= 90 ? AppColors.success : AppColors.primary),
        const SizedBox(height: AppSpace.sm),
        Text('$solved / $total savol mashqda toʻgʻri yechilgan', style: AppText.caption.c(AppColors.ink3)),
      ],
    ),
  );
}
