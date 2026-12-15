import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'settings.dart';
import 'topics.dart';

/// Haftalik TOP-10: dushanbadan beri to'g'ri javoblar soni.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<dynamic> _future = Api.instance.get('/leaderboard/');

  void _reload() => setState(() {
    _future = Api.instance.get('/leaderboard/');
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Reyting')),
        body: FutureBuilder<dynamic>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const SkeletonPage(cards: 5);
            if (snap.hasError) return ErrorState(error: snap.error, onRetry: _reload);
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: LeaderboardView(
                data: Map<String, dynamic>.from(snap.data as Map),
                onSettings: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
                  _reload();
                },
                onStart: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TopicsScreen()));
                  _reload();
                },
              ),
            );
          },
        ),
      );
}

/// Reyting tarkibi — faqat ma'lumotdan chiziladi (testlash uchun alohida).
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({super.key, required this.data, required this.onSettings, this.onStart});
  final Map<String, dynamic> data;
  final VoidCallback onSettings;

  /// Bo'sh holatdagi "Mashq boshlash" (bo'lmasa tugma ko'rsatilmaydi).
  final VoidCallback? onStart;

  String _date(String iso) {
    final p = iso.split('-');
    return '${p[2]}.${p[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final top = List<Map>.from(data['top'] as List);
    final me = data['me'] as Map?;
    final hidden = data['hidden'] == true;
    final toTop = data['to_top'] as int? ?? 0;
    return ScreenList(children: [
      _MyHero(
        correct: data['my_correct'] as int,
        rank: me?['rank'] as int?,
        participants: data['participants'] as int,
        hidden: hidden,
        toTop: toTop,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.xs, AppSpace.sm, AppSpace.xs, 0),
        child: Row(children: [
          Expanded(child: Semantics(header: true, child: Text('Haftalik TOP-10', style: AppText.h3))),
          AppBadge(
            '${_date(data['week_start'] as String)} – ${_date(data['week_end'] as String)}',
            color: AppColors.ink2,
            background: AppColors.surface2,
            icon: Icons.calendar_today_outlined,
          ),
        ]),
      ),
      if (top.isEmpty)
        EmptyState(
          compact: true,
          icon: Icons.emoji_events_outlined,
          title: 'Bu hafta birinchi boʻling!',
          message: 'Hali hech kim savol yechmadi — birinchi toʻgʻri javob sizni TOP-10 ga olib chiqadi.',
          actionLabel: onStart == null ? null : 'Mashq boshlash',
          onAction: onStart,
        )
      else
        ListGroup(padding: EdgeInsets.zero, children: [for (final r in top) _Row(r: r)]),
      Text(
        'Shu hafta eng koʻp toʻgʻri javob berganlar. Har dushanba yangidan boshlanadi.',
        textAlign: TextAlign.center,
        style: AppText.sub,
      ),
      Center(
        child: AppButton(
          kind: ButtonKind.text,
          onPressed: onSettings,
          icon: hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          label: hidden ? 'Siz reytingda yashiringansiz — sozlash' : 'Reytingda koʻrinishni sozlash',
        ),
      ),
    ]);
  }
}

/// Sizning natijangiz — hero: to'g'ri javoblar katta raqamda, o'rin alohida plitkada.
class _MyHero extends StatelessWidget {
  const _MyHero({required this.correct, required this.rank, required this.participants, required this.hidden, required this.toTop});
  final int correct;
  final int? rank;
  final int participants;
  final bool hidden;
  final int toTop;

  @override
  Widget build(BuildContext context) => HeroPanel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(right: 80),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Sizning natijangiz', style: HeroPanel.sub),
          Text('$correct', style: HeroPanel.number),
          Text('toʻgʻri javob shu hafta', style: HeroPanel.sub),
          if (toTop > 0) ...[
            const SizedBox(height: AppSpace.sm),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.trending_up_rounded, size: AppIcon.sm, color: AppColors.onPrimary),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text('TOP-10 ga kirish uchun yana $toTop ta toʻgʻri javob kerak', style: AppText.bodySm.c(AppColors.onPrimary)),
              ),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: AppSpace.lg),
      FigureRow(children: [
        FigureTile(value: rank != null ? '$rank' : '—', label: hidden ? 'yashirin' : 'oʻrin', onHero: true),
        FigureTile(value: '$participants', label: 'ishtirokchi', onHero: true),
      ]),
    ]),
  );
}

/// Reyting qatori. O'z qatoringiz: fon, chapda ko'k chiziq, "Siz" belgisi va qalin ism (faqat rangga tayanmaydi).
class _Row extends StatelessWidget {
  const _Row({required this.r});
  final Map r;

  @override
  Widget build(BuildContext context) {
    final rank = r['rank'] as int;
    final isMe = r['is_me'] == true;
    final name = r['name'] as String;
    final podium = rank <= 3;
    return Semantics(
      label: '$rank-oʻrin, $name${isMe ? ' (siz)' : ''}, ${r['correct']} ta toʻgʻri',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: isMe ? AppColors.primarySoft : null,
          border: isMe ? Border(left: BorderSide(color: AppColors.primary, width: 4)) : null,
        ),
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.fromLTRB(isMe ? AppSpace.cardPad - 4 : AppSpace.cardPad, AppSpace.sm, AppSpace.cardPad, AppSpace.sm),
        child: Row(children: [
          // O'rin: 1–3 — ko'k doira, qolganlari — kulrang raqam
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: podium ? AppColors.primarySoft : null, shape: BoxShape.circle),
            child: Text('$rank', style: AppText.numXs.c(podium ? AppColors.onPrimarySoft : AppColors.ink3)),
          ),
          const SizedBox(width: AppSpace.sm),
          InitialAvatar(name: name, size: 36, filled: isMe),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Row(children: [
              Flexible(
                child: Text(name, overflow: TextOverflow.ellipsis, style: AppText.bodyMd.w(isMe ? FontWeight.w700 : FontWeight.w500)),
              ),
              if (isMe) ...[
                const SizedBox(width: AppSpace.sm),
                AppBadge('Siz', color: AppColors.primary, solid: true),
              ],
            ]),
          ),
          const SizedBox(width: AppSpace.sm),
          Text('${r['correct']}', style: AppText.numSm),
        ]),
      ),
    );
  }
}
