import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'exam_start.dart';
import 'result.dart';
import 'settings.dart';

/// Profil: shaxs, 4 ta ko'rsatkich (yoki bo'sh holat + CTA), kuchsiz biletlar, biletlar bo'yicha progress, oxirgi urinishlar.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<dynamic> _future = Api.instance.get('/stats/');
  bool _showAllTopics = false;

  void _reload() => setState(() {
    _future = Api.instance.get('/stats/');
  });

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (mounted) _reload(); // ism o'zgargan bo'lishi mumkin
  }

  Future<void> _openResult(Map exam) async {
    try {
      final r = await Api.instance.get('/sessions/${exam['id']}/result/');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(result: r)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _openExam() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExamStartScreen()));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final user = Api.instance.user ?? const {};
    final first = user['first_name'] as String?;
    final name = (first != null && first.isNotEmpty) ? first : (user['username'] as String? ?? '');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(onPressed: _openSettings, tooltip: 'Sozlamalar', icon: const Icon(Icons.settings_outlined)),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: FutureBuilder<dynamic>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const SkeletonPage(cards: 4);
          if (snap.hasError) return ErrorState(error: snap.error, onRetry: _reload);
          final st = snap.data as Map;
          final recent = List<Map>.from(st['recent_exams'] as List);
          final practiced = List<Map>.from(st['practiced_topics'] as List);
          final weakest = List<Map>.from(st['weakest_topics'] as List);
          final totalExams = st['total_exams'] as int;
          final shownPracticed = _showAllTopics ? practiced : practiced.take(5).toList();
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: AppSpace.screenPadding,
              children: [
                Row(children: [
                  InitialAvatar(name: name),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: AppText.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (user['username'] != null)
                        Text('@${user['username']}', style: AppText.bodySm.c(AppColors.ink3)),
                    ]),
                  ),
                ]),
                const SizedBox(height: AppSpace.xl),
                if (totalExams == 0)
                  EmptyState(
                    compact: true,
                    icon: Icons.flag_outlined,
                    title: 'Hali imtihon topshirmagansiz',
                    message: 'Birinchi urinishdan keyin bu yerda natijalaringiz va oʻsishingiz koʻrinadi.',
                    actionLabel: 'Imtihonni boshlash',
                    onAction: _openExam,
                  )
                else
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpace.sm,
                    crossAxisSpacing: AppSpace.sm,
                    childAspectRatio: 2.1,
                    children: [
                      StatTile(
                        value: '$totalExams',
                        label: 'Jami imtihonlar',
                        icon: Icons.assignment_outlined,
                        color: AppColors.teal,
                        background: AppColors.tealSoft,
                      ),
                      StatTile(
                        value: '${st['passed_exams']}',
                        label: 'Oʻtganlar',
                        icon: Icons.verified_outlined,
                        color: AppColors.success,
                        background: AppColors.successSoft,
                      ),
                      StatTile(
                        value: '${st['average_percent']}%',
                        label: 'Oʻrtacha ball',
                        icon: Icons.insights_rounded,
                        color: AppColors.violet,
                        background: AppColors.violetSoft,
                      ),
                      StatTile(
                        value: '${st['best_percent']}%',
                        label: 'Eng yaxshi natija',
                        icon: Icons.emoji_events_outlined,
                        color: AppColors.primaryText,
                        background: AppColors.primarySoft,
                      ),
                    ],
                  ),
                if (weakest.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xl),
                  const SectionHeader('Eʼtibor bering'),
                  for (final t in weakest) ...[
                    _WeakTopic(
                      t: t,
                      onPractice: () async {
                        await startPractice(context, t['slug'] as String);
                        _reload();
                      },
                    ),
                    const SizedBox(height: AppSpace.sm),
                  ],
                ],
                if (practiced.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xl),
                  SectionHeader(
                    'Biletlar boʻyicha',
                    action: practiced.length > 5 ? (_showAllTopics ? 'Yigʻish' : 'Hammasi (${practiced.length})') : null,
                    onAction: () => setState(() => _showAllTopics = !_showAllTopics),
                  ),
                  AppCard(
                    child: Column(children: [
                      for (var i = 0; i < shownPracticed.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpace.md),
                        _TopicProgress(t: shownPracticed[i]),
                      ],
                    ]),
                  ),
                ],
                const SizedBox(height: AppSpace.xl),
                const SectionHeader('Oxirgi urinishlar'),
                if (recent.isEmpty)
                  Text('Mashq yoki imtihon yakunlagach, natijalar shu yerda chiqadi.', style: AppText.bodySm.c(AppColors.ink3))
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (var i = 0; i < recent.length; i++) ...[
                        if (i > 0) const Divider(indent: 68),
                        _RecentRow(e: recent[i], onTap: () => _openResult(recent[i])),
                      ],
                    ]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeakTopic extends StatelessWidget {
  const _WeakTopic({required this.t, required this.onPractice});
  final Map t;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    final p = t['percent'] as int;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.sm, AppSpace.md),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${t['name']}', style: AppText.bodyMd.w(FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpace.sm),
            Row(children: [
              Expanded(child: AppProgressBar(value: p / 100, height: 6, color: AppColors.danger)),
              const SizedBox(width: AppSpace.sm),
              Text('$p%', style: AppText.label.c(AppColors.danger)),
            ]),
          ]),
        ),
        const SizedBox(width: AppSpace.sm),
        AppButton(label: 'Mashq', kind: ButtonKind.text, icon: Icons.play_arrow_rounded, onPressed: onPractice),
      ]),
    );
  }
}

class _TopicProgress extends StatelessWidget {
  const _TopicProgress({required this.t});
  final Map t;

  @override
  Widget build(BuildContext context) {
    final p = t['percent'] as int;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('${t['name']}', style: AppText.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: AppSpace.sm),
        Text('$p%', style: AppText.label.c(p >= 90 ? AppColors.success : AppColors.ink2)),
      ]),
      const SizedBox(height: AppSpace.xs),
      AppProgressBar(value: p / 100, height: 6, color: p >= 90 ? AppColors.success : AppColors.primary),
    ]);
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.e, required this.onTap});
  final Map e;
  final VoidCallback onTap;

  static String _date(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} · ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final isExam = e['mode'] == 'exam';
    final passed = e['is_passed'] == true;
    final color = !isExam ? AppColors.ink2 : (passed ? AppColors.success : AppColors.danger);
    final title = isExam ? 'Imtihon' : (e['mode'] == 'mistakes' ? 'Xatolar ustida ishlash' : 'Mashq · ${e['topic'] ?? ''}');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
        child: Row(children: [
          IconTile(
            icon: isExam ? Icons.timer_outlined : Icons.menu_book_outlined,
            color: isExam ? AppColors.violet : AppColors.teal,
            background: isExam ? AppColors.violetSoft : AppColors.tealSoft,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.bodyMd.w(FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(_date(e['started_at'] as String), style: AppText.caption.c(AppColors.ink3)),
            ]),
          ),
          const SizedBox(width: AppSpace.sm),
          AppBadge(
            '${e['score']}/${e['total_questions']}',
            color: color,
            background: isExam ? null : AppColors.surface2,
            icon: isExam ? (passed ? Icons.check_rounded : Icons.close_rounded) : null,
          ),
          const SizedBox(width: AppSpace.xs),
          Icon(Icons.chevron_right_rounded, color: AppColors.ink4),
        ]),
      ),
    );
  }
}
