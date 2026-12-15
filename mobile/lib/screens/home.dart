import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/road_art.dart';
import '../widgets/ui.dart';
import 'quiz.dart';

/// Bosh ekran: keyingi bilet (hero), davom ettirish/xatolar, bugungi maqsad va hafta, umumiy tayyorgarlik.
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

  /// Hero tugmasi: yarim qolgan biletni davom ettiradi yoki yangi mashq boshlaydi.
  Future<void> _ticket(Map ticket) {
    final session = ticket['session'] as Map?;
    return _openSession(
      () => session != null
          ? Api.instance.get('/sessions/${session['id']}/')
          : Api.instance.post('/topics/${ticket['slug']}/practice/'),
    );
  }

  Future<void> _resume(Map current) => _openSession(
    () => current['mode'] == 'exam'
        ? Api.instance.post('/exams/') // ochiq imtihonni davom ettiradi
        : Api.instance.get('/sessions/${current['id']}/'),
  );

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
                onTicket: _ticket,
                onResume: _resume,
                onMistakes: () => _openSession(() => Api.instance.post('/mistakes/')),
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
class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.data,
    required this.userName,
    required this.onTicket,
    required this.onResume,
    required this.onMistakes,
    required this.onOpenTab,
    this.busy = false,
  });

  final Map<String, dynamic> data;
  final String userName;
  final bool busy;
  final ValueChanged<Map> onTicket;
  final ValueChanged<Map> onResume;
  final VoidCallback onMistakes;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final daily = Map<String, dynamic>.from(data['daily'] as Map);
    final current = data['current'] as Map?;
    final ticket = data['next_ticket'] as Map?;
    // Server hali eski versiyada bo'lsa maydon yo'q — "hammasi yechildi" deb adashtirmaslik uchun
    // hero biletlar ro'yxatiga yo'naltiradi
    final known = data.containsKey('next_ticket');
    final ticketSession = ticket?['session'] as Map?;
    final solvedTickets = data['tickets_solved'] as int? ?? 0;
    final mistakes = data['mistakes_count'] as int? ?? 0;
    final overall = Map<String, dynamic>.from(data['overall'] as Map);

    final subtitle = !known
        ? 'Bugungi mashqqa tayyormisiz?'
        : ticket == null
        ? 'Endi imtihon sharoitida sinab koʻramiz'
        : ticketSession != null
            ? '${ticket['name']} yarim qoldi, davom etamiz'
            : solvedTickets > 0
                ? '$solvedTickets ta bilet yechildi, davom etamiz'
                : 'Birinchi biletdan boshlaymiz';

    // Hero'dagi bilet sessiyasidan boshqa ochiq sessiya (imtihon, xatolar yoki boshqa bilet)
    final otherCurrent = current != null && current['id'] != ticketSession?['id'] ? current : null;

    final children = <Widget>[
      _Header(name: userName, subtitle: subtitle, onAvatar: () => onOpenTab(4)),
      _Hero(
        ticket: ticket,
        known: known,
        busy: busy,
        onPressed: !known ? () => onOpenTab(1) : (ticket != null ? () => onTicket(ticket) : () => onOpenTab(2)),
      ),
      if (otherCurrent != null) _ResumeRow(current: otherCurrent, onTap: busy ? null : () => onResume(otherCurrent)),
      if (mistakes > 0) _MistakesRow(count: mistakes, onTap: busy ? null : onMistakes),
      _GoalCard(daily: daily),
      _Overall(solved: overall['solved'] as int, total: overall['total'] as int),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.xl, AppSpace.screen, AppSpace.screen),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpace.gap),
          Appear(delay: Duration(milliseconds: 30 * i.clamp(0, 8)), child: children[i]),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.subtitle, required this.onAvatar});
  final String name, subtitle;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name.isEmpty ? 'Salom!' : 'Salom, $name', style: AppText.h1),
            const SizedBox(height: 2),
            Text(subtitle, style: AppText.bodySm.copyWith(fontSize: 13, color: AppColors.ink3)),
          ],
        ),
      ),
      const SizedBox(width: AppSpace.md),
      Semantics(
        button: true,
        label: 'Profil',
        child: InkResponse(
          onTap: onAvatar,
          radius: 28,
          child: InitialAvatar(name: name, size: 48),
        ),
      ),
    ],
  );
}

/// Hero: har doim keyingi yechilmagan bilet — ekrandagi yagona asosiy tugma.
/// Yarim qolgan bilet — "Davom ettirish" va yechilganlar soni; hammasi yechilgan — imtihonga taklif.
class _Hero extends StatelessWidget {
  const _Hero({required this.ticket, required this.busy, required this.onPressed, this.known = true});
  final Map? ticket;
  final bool known;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final session = t?['session'] as Map?;
    final sub = AppText.bodySm.copyWith(fontSize: 13, color: AppColors.onPrimaryMuted);

    final List<Widget> body;
    final String cta;
    if (!known) {
      body = [
        Text('Biletlar', style: sub),
        const SizedBox(height: AppSpace.xs),
        Text('Mashqni davom ettiring', style: AppText.h1.copyWith(fontSize: 26, color: AppColors.onPrimary)),
      ];
      cta = 'Biletni tanlash';
    } else if (t == null) {
      body = [
        Text('Hamma biletlar yechildi', style: sub),
        const SizedBox(height: AppSpace.xs),
        Text('Imtihonga tayyormisiz?', style: AppText.h1.copyWith(fontSize: 26, color: AppColors.onPrimary)),
        const SizedBox(height: AppSpace.xs),
        Text('Haqiqiy imtihon sharoitida oʻzingizni sinang', style: sub),
      ];
      cta = 'Imtihonni boshlash';
    } else {
      final answered = session?['answered_count'] as int? ?? 0;
      final total = session?['total_questions'] as int? ?? (t['question_count'] as int? ?? 0);
      body = [
        Text(session != null ? 'Yarim qolgan bilet' : 'Keyingi bilet', style: sub),
        Text('${t['number']}', style: AppText.hero.c(AppColors.onPrimary), semanticsLabel: '${t['name']}'),
        Text(session != null ? '$answered / $total savol yechildi' : '${t['question_count']} ta savol', style: sub),
        if (session != null) ...[
          const SizedBox(height: AppSpace.sm),
          FractionallySizedBox(
            widthFactor: .6,
            alignment: Alignment.centerLeft,
            child: AppProgressBar(
              value: total == 0 ? 0 : answered / total,
              height: 4,
              color: AppColors.onPrimary,
              track: AppColors.primaryPressed,
            ),
          ),
        ],
      ];
      cta = session != null ? 'Davom ettirish' : 'Biletni boshlash';
    }

    return ClipRRect(
      borderRadius: AppRadius.rHero,
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            // Yo'l hero balandligi bo'yicha cho'ziladi (katta shriftda ham pastgacha yetadi)
            const Positioned(right: 0, top: 0, bottom: 0, child: HeroRoad()),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Matn yo'l chiziqlari ustiga tushmasin — o'ng tomonda yo'l uchun joy qoldiriladi
                  Padding(
                    padding: const EdgeInsets.only(right: 80),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
                  ),
                  const SizedBox(height: 18),
                  _HeroButton(label: cta, loading: busy, onPressed: onPressed),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hero ichidagi oq tugma (ko'k fonda): balandligi kamida 50, matn kerak bo'lsa ikki qatorga o'tadi.
class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.loading, required this.onPressed});
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    enabled: !loading,
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? () {} : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.signWhite,
          foregroundColor: AppColors.onHeroButton,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.rButton),
        ),
        child: loading
            ? const SizedBox(
                width: AppIcon.sm,
                height: AppIcon.sm,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onHeroButton),
              )
            : Text(label, textAlign: TextAlign.center, style: AppText.button.c(AppColors.onHeroButton)),
      ),
    ),
  );
}

/// Ixcham qator-karta: ikon, sarlavha, izoh, strelka. Balandligi kamida 56.
class _QuickRow extends StatelessWidget {
  const _QuickRow({required this.icon, required this.color, required this.background, required this.title, required this.subtitle, this.onTap});
  final IconData icon;
  final Color color, background;
  final String title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.cardPad, vertical: AppSpace.md),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          IconTile(icon: icon, color: color, background: background, size: 40),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyMd.w(FontWeight.w500)),
                Text(subtitle, style: AppText.caption.copyWith(fontSize: 13, color: AppColors.ink3)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_outlined, color: AppColors.ink3),
        ],
      ),
    ),
  );
}

class _ResumeRow extends StatelessWidget {
  const _ResumeRow({required this.current, required this.onTap});
  final Map current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isExam = current['mode'] == 'exam';
    final answered = current['answered_count'] as int? ?? 0;
    final total = current['total_questions'] as int? ?? 0;
    final what = isExam
        ? 'Imtihon · ${((current['time_left'] as int? ?? 0) ~/ 60)} daqiqa qoldi'
        : (current['topic'] as String? ?? 'Xatolar ustida ishlash');
    return _QuickRow(
      icon: isExam ? Icons.timer_outlined : Icons.play_circle_outline,
      color: AppColors.primaryText,
      background: AppColors.primarySoft,
      title: 'Davom ettirish: $what',
      subtitle: '$answered / $total savol yechildi',
      onTap: onTap,
    );
  }
}

class _MistakesRow extends StatelessWidget {
  const _MistakesRow({required this.count, required this.onTap});
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _QuickRow(
    icon: Icons.replay_outlined,
    color: AppColors.danger,
    background: AppColors.dangerSoft,
    title: 'Xatolarim',
    subtitle: '$count ta savolni qayta yeching',
    onTap: onTap,
  );
}

/// Bugungi maqsad + joriy hafta (Du–Ya): maqsad bajarilgan kun — ko'k doira, bugun — ko'k halqa.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.daily});
  final Map<String, dynamic> daily;

  @override
  Widget build(BuildContext context) {
    final goal = daily['goal'] as int;
    final today = daily['today'] as int;
    // Eski server versiyasida `calendar_week` yo'q — oxirgi 7 kun ko'rsatiladi
    final week = List<Map>.from((daily['calendar_week'] ?? daily['week']) as List);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap: katta shriftda hisob sarlavha tagiga tushadi, kesilmaydi
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: [
              Text('Bugungi maqsad', style: AppText.h3.copyWith(fontSize: 15)),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$today', style: AppText.numMd.copyWith(fontSize: 20)),
                  TextSpan(text: ' / $goal savol', style: AppText.caption.c(AppColors.ink3)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [for (final d in week) Expanded(child: _Day(day: d))],
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day});
  final Map day;

  @override
  Widget build(BuildContext context) {
    final done = day['reached'] == true;
    final isToday = day['is_today'] == true;
    final count = day['count'] as int? ?? 0;
    final label = day['label'] as String;
    final state = done ? 'maqsad bajarildi' : (count > 0 ? '$count ta savol' : 'mashq yoʻq');
    return Semantics(
      label: '$label${isToday ? ', bugun' : ''}: $state',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? AppColors.primary : (isToday ? null : AppColors.surface2),
              border: isToday && !done ? Border.all(color: AppColors.primary, width: 2) : null,
            ),
            child: done ? const Icon(Icons.check, color: AppColors.onPrimary, size: AppIcon.xs) : null,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            label,
            style: AppText.caption.copyWith(
              fontSize: 11,
              color: isToday ? AppColors.primaryText : AppColors.ink3,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// Imtihonga tayyorgarlik: mashqda to'g'ri yechilgan savollar / jami. 0 bo'lsa chiziq chizilmaydi.
class _Overall extends StatelessWidget {
  const _Overall({required this.solved, required this.total});
  final int solved, total;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          children: [
            Text('Imtihonga tayyorgarlik', style: AppText.bodyMd.w(FontWeight.w500)),
            Text('$solved / $total', style: AppText.bodySm.copyWith(fontSize: 13, color: AppColors.ink3)),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppProgressBar(value: total == 0 ? 0 : solved / total, height: 4),
      ],
    ),
  );
}
