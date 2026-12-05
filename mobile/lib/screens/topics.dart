import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

enum _Filter { all, fresh, active, done }

/// Biletlar: tavsiya etilgan keyingi bilet, filtr chiplari (sonlari bilan) va katakchalar to'ri.
class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  late Future<List<dynamic>> _future = _load();
  _Filter _filter = _Filter.all;
  String? _opening; // ochilayotgan bilet (tugmada spinner)

  /// 90% va undan yuqori — bilet "tugallangan" hisoblanadi.
  static const _doneAt = 90;

  Future<List<dynamic>> _load() async => List<dynamic>.from(await Api.instance.get('/topics/'));

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _open(Map topic) async {
    if (_opening != null) return;
    setState(() => _opening = topic['slug'] as String);
    await startPractice(context, topic['slug'] as String);
    if (!mounted) return;
    setState(() => _opening = null);
    _reload();
  }

  static int _p(dynamic t) => t['progress'] as int;

  bool _match(dynamic t, _Filter f) => switch (f) {
        _Filter.all => true,
        _Filter.fresh => _p(t) == 0,
        _Filter.active => _p(t) > 0 && _p(t) < _doneAt,
        _Filter.done => _p(t) >= _doneAt,
      };

  /// Keyingi tavsiya: avval boshlangan, lekin tugallanmagan bilet; bo'lmasa — birinchi boshlanmagani.
  Map? _next(List<dynamic> topics) {
    for (final t in topics) {
      if (_p(t) > 0 && _p(t) < _doneAt) return t as Map;
    }
    for (final t in topics) {
      if (_p(t) == 0) return t as Map;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Biletlar')),
      body: FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const SkeletonPage(grid: true);
          if (snap.hasError) {
            final e = snap.error;
            if (e is ApiException && e.unauthorized) {
              WidgetsBinding.instance.addPostFrameCallback((_) => showError(context, e));
            }
            return ErrorState(error: e, onRetry: _reload);
          }
          final topics = snap.data!;
          if (topics.isEmpty) {
            return EmptyState(
              icon: Icons.style_outlined,
              title: 'Biletlar tez orada qoʻshiladi',
              message: 'Hozircha mashq uchun bilet yoʻq. Birozdan keyin yangilab koʻring.',
              actionLabel: 'Yangilash',
              onAction: _reload,
            );
          }
          final total = topics.fold<int>(0, (s, t) => s + (t['question_count'] as int? ?? 0));
          final solved = topics.fold<double>(0, (s, t) => s + (t['question_count'] as int? ?? 0) * _p(t) / 100);
          final overall = total == 0 ? 0 : (solved * 100 / total).round();
          final next = _next(topics);
          final shown = topics.where((t) => _match(t, _filter)).toList();
          int count(_Filter f) => topics.where((t) => _match(t, f)).length;

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, 0),
                  sliver: SliverList.list(children: [
                    _Overview(percent: overall, total: total, solved: solved.round()),
                    if (next != null) ...[
                      const SizedBox(height: AppSpace.md),
                      _NextCard(topic: next, loading: _opening == next['slug'], onTap: () => _open(next)),
                    ],
                    const SizedBox(height: AppSpace.lg),
                  ]),
                ),
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
                    child: Row(children: [
                      for (final (f, label) in [
                        (_Filter.all, 'Hammasi'),
                        (_Filter.fresh, 'Boshlanmagan'),
                        (_Filter.active, 'Jarayonda'),
                        (_Filter.done, 'Tugallangan'),
                      ]) ...[
                        AppChip(label: label, count: count(f), selected: _filter == f, onTap: () => setState(() => _filter = f)),
                        const SizedBox(width: AppSpace.sm),
                      ],
                    ]),
                  ),
                ),
                if (shown.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    sliver: SliverToBoxAdapter(
                      child: Text('Bu boʻlimda hozircha bilet yoʻq.', textAlign: TextAlign.center, style: AppText.bodySm.c(AppColors.ink3)),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.md, AppSpace.screen, AppSpace.xl),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 96,
                        mainAxisSpacing: AppSpace.sm,
                        crossAxisSpacing: AppSpace.sm,
                        childAspectRatio: .86,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _TicketTile(
                          topic: shown[i] as Map,
                          loading: _opening == shown[i]['slug'],
                          onTap: () => _open(shown[i] as Map),
                        ),
                        childCount: shown.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.percent, required this.total, required this.solved});
  final int percent;
  final int total;
  final int solved;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text('Umumiy tayyorgarlik', style: AppText.label.c(AppColors.ink3))),
            Text('$percent%', style: AppText.numMd),
          ]),
          const SizedBox(height: AppSpace.sm),
          AppProgressBar(value: percent == 0 ? .02 : percent / 100, color: percent >= 90 ? AppColors.success : AppColors.primary),
          const SizedBox(height: AppSpace.sm),
          Text('$solved / $total savol mashqda toʻgʻri yechilgan', style: AppText.caption.c(AppColors.ink3)),
        ]),
      );
}

/// "Keyingi tavsiya" — yo'l belgisi uslubidagi yagona ko'k panel.
class _NextCard extends StatelessWidget {
  const _NextCard({required this.topic, required this.loading, required this.onTap});
  final Map topic;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = topic['progress'] as int;
    final q = topic['question_count'] as int?;
    return Pressable(
      enabled: !loading,
      scale: .985,
      child: Material(
        color: AppColors.primary,
        borderRadius: AppRadius.rMd,
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: AppRadius.rMd,
          child: Container(
            margin: const EdgeInsets.all(AppSpace.xs + 2),
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(border: Border.all(color: AppColors.signWhite, width: 2), borderRadius: AppRadius.rSm),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.signWhite, borderRadius: AppRadius.rSm),
                child: Text('${topic['order']}', style: AppText.numMd.c(AppColors.primary)),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p > 0 ? 'Davom eting' : 'Keyingi bilet', style: AppText.caption.c(AppColors.onPrimary.withValues(alpha: .85))),
                  Text(
                    '${topic['name']}',
                    style: AppText.h3.c(AppColors.onPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    [if (q != null) '$q savol', if (p > 0) '$p% bajarildi'].join(' · '),
                    style: AppText.caption.c(AppColors.onPrimary.withValues(alpha: .85)),
                  ),
                ]),
              ),
              loading
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onPrimary))
                  : const Icon(Icons.play_arrow_rounded, color: AppColors.onPrimary, size: 28),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({required this.topic, required this.loading, required this.onTap});
  final Map topic;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = topic['progress'] as int;
    final done = p >= _TopicsScreenState._doneAt;
    final started = p > 0;
    return Semantics(
      button: true,
      label: '${topic['order']}-bilet, $p% bajarilgan',
      child: Pressable(
        scale: .96,
        child: Material(
          color: done ? AppColors.successSoft : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.rMd,
            side: BorderSide(color: done ? AppColors.success : AppColors.line, width: done ? 1.5 : 1),
          ),
          child: InkWell(
            borderRadius: AppRadius.rMd,
            onTap: loading ? null : onTap,
            child: Stack(children: [
              if (done)
                Positioned(
                  top: AppSpace.xs + 2,
                  right: AppSpace.xs + 2,
                  child: Icon(Icons.check_circle_rounded, size: AppIcon.xs, color: AppColors.success),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpace.sm),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  loading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text('${topic['order']}', style: AppText.numMd.c(done ? AppColors.success : AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(
                    started ? '$p%' : 'yangi',
                    style: AppText.caption.c(done ? AppColors.success : (started ? AppColors.ink2 : AppColors.ink3)),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AppProgressBar(
                    value: p / 100,
                    height: 4,
                    color: done ? AppColors.success : AppColors.primary,
                    track: done ? AppColors.success.withValues(alpha: .2) : AppColors.line,
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
