import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'game.dart';
import 'quiz.dart';
import 'saved.dart';
import 'search.dart';
import 'settings.dart';
import 'signs.dart';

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
      () => session != null ? Api.instance.get('/sessions/${session['id']}/') : Api.instance.post('/topics/${ticket['slug']}/practice/'),
    );
  }

  Future<void> _resume(Map current) => _openSession(
    () => current['mode'] == 'exam'
        ? Api.instance.post('/exams/') // ochiq imtihonni davom ettiradi
        : Api.instance.get('/sessions/${current['id']}/'),
  );

  void _drive() => GameScreen.open(context);

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _reload();
  }

  Future<void> _examDate() async {
    if (await pickExamDate(context) && mounted) _reload();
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
              // O'yin internetsiz ishlaydi — server javob bermasa ham ochsa bo'ladi
              return Column(
                children: [
                  Expanded(
                    child: ErrorState(error: e, onRetry: _reload),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.screen),
                    child: DriveCard(onTap: _drive),
                  ),
                ],
              );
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
                onDrive: _drive,
                onSaved: () => _push(const SavedScreen()),
                onSearch: () => _push(const SearchScreen()),
                onExamDate: _examDate,
                onSigns: () => _push(const SignsScreen()),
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
    this.onDrive,
    this.onSaved,
    this.onSearch,
    this.onExamDate,
    this.onSigns,
    this.busy = false,
  });

  /// 3D avtodrom (to'liq ekranli o'yin). null bo'lsa karta ko'rsatilmaydi.
  final VoidCallback? onDrive;

  /// null bo'lsa tegishli karta/tugma ko'rsatilmaydi.
  final VoidCallback? onSaved, onSearch, onExamDate, onSigns;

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
      _Header(name: userName, subtitle: subtitle, onAvatar: () => onOpenTab(4), onSearch: onSearch),
      _Hero(
        ticket: ticket,
        known: known,
        busy: busy,
        onPressed: !known ? () => onOpenTab(1) : (ticket != null ? () => onTicket(ticket) : () => onOpenTab(2)),
      ),
      if (otherCurrent != null) _ResumeRow(current: otherCurrent, onTap: busy ? null : () => onResume(otherCurrent)),
      if (mistakes > 0) _MistakesRow(count: mistakes, onTap: busy ? null : onMistakes),
      // Eski serverda bu maydonlar yo'q — kartalar chiqmaydi
      if (onSaved != null && data.containsKey('saved_count')) _SavedRow(count: data['saved_count'] as int, onTap: busy ? null : onSaved),
      if (onSigns != null)
        ActionCard(
          icon: Icons.signpost_outlined,
          color: AppColors.primaryText,
          background: AppColors.primarySoft,
          title: 'Yoʻl belgilari',
          subtitle: 'Rasmi va maʼnosi bilan',
          onTap: busy ? null : onSigns,
        ),
      if (onExamDate != null && data.containsKey('exam_days_left'))
        _ExamDateRow(date: data['exam_date'] as String?, daysLeft: data['exam_days_left'] as int?, onTap: busy ? null : onExamDate),
      if (onDrive != null) DriveCard(onTap: busy ? null : onDrive),
      _GoalCard(daily: daily),
      _Overall(solved: overall['solved'] as int, total: overall['total'] as int),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.xl, AppSpace.screen, AppSpace.screen),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpace.gap),
          Appear(
            delay: Duration(milliseconds: 30 * i.clamp(0, 8)),
            child: children[i],
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.subtitle, required this.onAvatar, this.onSearch});
  final String name, subtitle;
  final VoidCallback onAvatar;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name.isEmpty ? 'Salom!' : 'Salom, $name', style: AppText.h1),
            const SizedBox(height: 2),
            Text(subtitle, style: AppText.sub),
          ],
        ),
      ),
      const SizedBox(width: AppSpace.sm),
      if (onSearch != null) IconButton(tooltip: 'Savol qidirish', onPressed: onSearch, icon: const Icon(Icons.search_rounded)),
      const SizedBox(width: AppSpace.xs),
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
    final sub = HeroPanel.sub;

    final List<Widget> body;
    final String cta;
    if (!known) {
      body = [Text('Biletlar', style: sub), const SizedBox(height: AppSpace.xs), Text('Mashqni davom ettiring', style: HeroPanel.title)];
      cta = 'Biletni tanlash';
    } else if (t == null) {
      body = [
        Text('Hamma biletlar yechildi', style: sub),
        const SizedBox(height: AppSpace.xs),
        Text('Imtihonga tayyormisiz?', style: HeroPanel.title),
        const SizedBox(height: AppSpace.xs),
        Text('Haqiqiy imtihon sharoitida oʻzingizni sinang', style: sub),
      ];
      cta = 'Imtihonni boshlash';
    } else {
      final answered = session?['answered_count'] as int? ?? 0;
      final total = session?['total_questions'] as int? ?? (t['question_count'] as int? ?? 0);
      body = [
        Text(session != null ? 'Yarim qolgan bilet' : 'Keyingi bilet', style: sub),
        Text('${t['number']}', style: HeroPanel.number, semanticsLabel: '${t['name']}'),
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

    return HeroPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Matn yo'l chiziqlari ustiga tushmasin — o'ng tomonda yo'l uchun joy qoldiriladi
          Padding(
            padding: const EdgeInsets.only(right: 80),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
          ),
          const SizedBox(height: 18),
          HeroButton(label: cta, loading: busy, onPressed: onPressed),
        ],
      ),
    );
  }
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
        : (current['topic'] as String? ?? (current['mode'] == 'saved' ? 'Saqlangan savollar' : 'Xatolar ustida ishlash'));
    return ActionCard(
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
  Widget build(BuildContext context) => ActionCard(
    icon: Icons.replay_outlined,
    color: AppColors.danger,
    background: AppColors.dangerSoft,
    title: 'Xatolarim',
    subtitle: '$count ta savolni qayta yeching',
    onTap: onTap,
  );
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.count, required this.onTap});
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ActionCard(
    icon: Icons.bookmark_border_rounded,
    color: AppColors.primaryText,
    background: AppColors.primarySoft,
    title: 'Saqlangan savollar',
    subtitle: count > 0 ? '$count ta savol' : 'Hali savol saqlamagansiz',
    onTap: onTap,
  );
}

class _ExamDateRow extends StatelessWidget {
  const _ExamDateRow({required this.date, required this.daysLeft, required this.onTap});
  final String? date;
  final int? daysLeft; // null — sana qo'yilmagan yoki o'tib ketgan
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ActionCard(
    icon: Icons.event_outlined,
    color: AppColors.primaryText,
    background: AppColors.primarySoft,
    title: daysLeft == null
        ? 'Imtihon sanasini belgilang'
        : (daysLeft == 0 ? 'Imtihon bugun. Omad!' : 'Imtihongacha $daysLeft kun'),
    subtitle: daysLeft == null ? 'Necha kun qolgani shu yerda koʻrinadi' : formatDate(date!),
    onTap: onTap,
  );
}

/// 3D avtodrom: maydonda haydash mashqi (ilova ichida, internetsiz).
class DriveCard extends StatelessWidget {
  const DriveCard({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ActionCard(
    icon: Icons.directions_car_outlined,
    color: AppColors.teal,
    background: AppColors.tealSoft,
    title: 'Haydash',
    subtitle: 'Avtodrom maydonida 3D mashq',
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
                TextSpan(
                  children: [
                    TextSpan(text: '$today', style: AppText.numMd.copyWith(fontSize: 20)),
                    TextSpan(text: ' / $goal savol', style: AppText.caption.c(AppColors.ink3)),
                  ],
                ),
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
            Text('$solved / $total', style: AppText.sub),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppProgressBar(value: total == 0 ? 0 : solved / total, height: 4),
      ],
    ),
  );
}
