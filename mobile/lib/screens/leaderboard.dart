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
    return ListView(
      padding: AppSpace.screenPadding,
      children: [
        Row(children: [
          Expanded(child: Text('Haftalik TOP-10', style: AppText.h1)),
          AppBadge(
            '${_date(data['week_start'] as String)} – ${_date(data['week_end'] as String)}',
            color: AppColors.ink2,
            background: AppColors.surface2,
            icon: Icons.calendar_today_outlined,
          ),
        ]),
        const SizedBox(height: AppSpace.xs),
        Text('Shu hafta eng koʻp toʻgʻri javob berganlar. Har dushanba yangidan boshlanadi.',
            style: AppText.bodySm.c(AppColors.ink3)),
        const SizedBox(height: AppSpace.lg),
        Appear(
          child: _MyCard(
            correct: data['my_correct'] as int,
            rank: me?['rank'] as int?,
            participants: data['participants'] as int,
            hidden: hidden,
            toTop: toTop,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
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
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < top.length; i++) ...[
                if (i > 0) const Divider(),
                _Row(r: top[i]),
              ],
            ]),
          ),
        const SizedBox(height: AppSpace.sm),
        Center(
          child: AppButton(
            kind: ButtonKind.text,
            onPressed: onSettings,
            icon: hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            label: hidden ? 'Siz reytingda yashiringansiz — sozlash' : 'Reytingda koʻrinishni sozlash',
          ),
        ),
      ],
    );
  }
}

class _MyCard extends StatelessWidget {
  const _MyCard({required this.correct, required this.rank, required this.participants, required this.hidden, required this.toTop});
  final int correct;
  final int? rank;
  final int participants;
  final bool hidden;
  final int toTop;

  @override
  Widget build(BuildContext context) {
    final soft = AppColors.onPrimary.withValues(alpha: .85);
    return Container(
      padding: const EdgeInsets.all(AppSpace.xs + 2),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.rMd),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.signWhite, width: 2),
          borderRadius: AppRadius.rSm,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sizning natijangiz', style: AppText.caption.c(soft)),
                Text.rich(TextSpan(children: [
                  TextSpan(text: '$correct', style: AppText.numLg.c(AppColors.onPrimary)),
                  TextSpan(text: '  toʻgʻri javob', style: AppText.bodySm.c(AppColors.onPrimary)),
                ])),
              ]),
            ),
            if (rank != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
                decoration: BoxDecoration(color: AppColors.signWhite, borderRadius: AppRadius.rSm),
                child: Column(children: [
                  Text('$rank', style: AppText.numLg.c(AppColors.primary)),
                  Text('oʻrin / $participants', style: AppText.caption.c(AppColors.signInk)),
                ]),
              )
            else if (hidden)
              Icon(Icons.visibility_off_outlined, color: soft),
          ]),
          if (toTop > 0) ...[
            const SizedBox(height: AppSpace.md),
            Row(children: [
              Icon(Icons.trending_up_rounded, size: AppIcon.sm, color: AppColors.onPrimary),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text('TOP-10 ga kirish uchun yana $toTop ta toʻgʻri javob kerak.', style: AppText.bodySm.c(AppColors.onPrimary)),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.r});
  final Map r;

  @override
  Widget build(BuildContext context) {
    final rank = r['rank'] as int;
    final isMe = r['is_me'] == true;
    final name = r['name'] as String;
    final podium = rank <= 3;
    return Container(
      color: isMe ? AppColors.primarySoft : null,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
      child: Row(children: [
        // 1–3 o'rin: halqali "medal" (rang semantikasiz — qizil/yashil xato/to'g'ri uchun band)
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: podium
              ? BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: rank == 1 ? AppColors.primary : AppColors.lineStrong, width: 2),
                )
              : null,
          child: Text('$rank', style: AppText.numSm.c(podium ? AppColors.ink : AppColors.ink3)),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Row(children: [
            Flexible(
              child: Text(name, overflow: TextOverflow.ellipsis, style: AppText.bodyMd.w(FontWeight.w600)),
            ),
            if (isMe) ...[
              const SizedBox(width: AppSpace.sm),
              AppBadge('Siz', color: AppColors.primary, solid: true),
            ],
          ]),
        ),
        const SizedBox(width: AppSpace.sm),
        Text('${r['correct']}', style: AppText.numMd),
        const SizedBox(width: AppSpace.xs),
        Text('toʻgʻri', style: AppText.caption.c(AppColors.ink3)),
      ]),
    );
  }
}
