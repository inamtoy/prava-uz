import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'themes.dart';

enum _Filter { all, fresh, active, done }

/// Mashq bo'limi: ikki yorliq — biletlar va mavzular.
class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Mashq'),
            bottom: TabBar(
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorColor: AppColors.primaryText,
              labelColor: AppColors.primaryText,
              unselectedLabelColor: AppColors.ink3,
              labelStyle: AppText.button,
              unselectedLabelStyle: AppText.button.w(FontWeight.w500),
              dividerColor: AppColors.line,
              tabs: const [Tab(text: 'Biletlar'), Tab(text: 'Mavzular')],
            ),
          ),
          body: const TabBarView(children: [_TicketsTab(), ThemesTab()]),
        ),
      );
}

/// Biletlar: tavsiya etilgan keyingi bilet, filtr chiplari (sonlari bilan) va katakchalar to'ri.
class _TicketsTab extends StatefulWidget {
  const _TicketsTab();

  @override
  State<_TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<_TicketsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true; // yorliq almashtirilganda qayta yuklanmasin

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
    super.build(context);
    return FutureBuilder<List<dynamic>>(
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
                    if (next != null) ...[
                      Appear(child: _NextHero(topic: next, loading: _opening == next['slug'], onTap: () => _open(next))),
                      const SizedBox(height: AppSpace.gap),
                    ],
                    Appear(child: _Overview(percent: overall, total: total, solved: solved.round())),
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
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.md, AppSpace.screen, AppSpace.xl),
                    sliver: SliverToBoxAdapter(
                      child: EmptyState(compact: true, icon: Icons.filter_list_rounded, title: 'Bu boʻlimda hozircha bilet yoʻq'),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.md, AppSpace.screen, AppSpace.xl),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 104,
                        mainAxisSpacing: AppSpace.sm + 2,
                        crossAxisSpacing: AppSpace.sm + 2,
                        childAspectRatio: .82,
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
      );
  }
}

/// Umumiy tayyorgarlik (bosh sahifadagi "Imtihonga tayyorgarlik" kartasi bilan bir xil).
class _Overview extends StatelessWidget {
  const _Overview({required this.percent, required this.total, required this.solved});
  final int percent;
  final int total;
  final int solved;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            children: [
              Text('Umumiy tayyorgarlik', style: AppText.bodyMd.w(FontWeight.w500)),
              Text('$solved / $total · $percent%', style: AppText.sub),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          AppProgressBar(value: percent / 100, height: 4),
        ]),
      );
}

/// Keyingi bilet — hero (namunadagi bosh sahifa bilan bir xil): katta raqam va yagona asosiy tugma.
class _NextHero extends StatelessWidget {
  const _NextHero({required this.topic, required this.loading, required this.onTap});
  final Map topic;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = topic['progress'] as int;
    final q = topic['question_count'] as int?;
    return HeroPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(right: 80),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p > 0 ? 'Davom etayotgan bilet' : 'Keyingi bilet', style: HeroPanel.sub),
            Text('${topic['order']}', style: HeroPanel.number, semanticsLabel: '${topic['name']}'),
            Text([if (q != null) '$q ta savol', if (p > 0) '$p% bajarildi'].join(' · '), style: HeroPanel.sub),
            if (p > 0) ...[
              const SizedBox(height: AppSpace.sm),
              FractionallySizedBox(
                widthFactor: .6,
                alignment: Alignment.centerLeft,
                child: AppProgressBar(value: p / 100, height: 4, color: AppColors.onPrimary, track: AppColors.primaryPressed),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 18),
        HeroButton(label: p > 0 ? 'Davom ettirish' : 'Biletni boshlash', loading: loading, onPressed: onTap),
      ]),
    );
  }
}

/// Bilet plitkasi: raqam katta; holat bir qarashda — fon, ikon va so'z:
/// yangi (oq, bo'sh doira) · jarayonda (ko'k foiz + chiziq) · tugagan (yashil fon, galochka).
class _TicketTile extends StatelessWidget {
  const _TicketTile({required this.topic, required this.loading, required this.onTap});
  final Map topic;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = topic['progress'] as int;
    final done = p >= _TicketsTabState._doneAt;
    final started = p > 0 && !done;
    final (bg, fg, status, icon) = done
        ? (AppColors.successSoft, AppColors.success, 'tugagan', Icons.check_circle_rounded)
        : started
            ? (AppColors.surface, AppColors.primaryText, '$p%', Icons.timelapse_rounded)
            : (AppColors.surface, AppColors.ink3, 'yangi', Icons.radio_button_unchecked_rounded);
    return Semantics(
      button: true,
      label: '${topic['order']}-bilet, ${done ? 'tugagan' : started ? '$p% bajarilgan' : 'boshlanmagan'}',
      excludeSemantics: true,
      child: Pressable(
        scale: .96,
        child: Material(
          color: bg,
          borderRadius: AppRadius.rButton,
          child: InkWell(
            borderRadius: AppRadius.rButton,
            onTap: loading ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.sm, AppSpace.sm, AppSpace.sm + 2),
              child: Column(children: [
                Align(alignment: Alignment.topRight, child: Icon(icon, size: AppIcon.xs, color: fg)),
                Expanded(
                  child: Center(
                    child: loading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${topic['order']}', style: AppText.numLg.c(done ? AppColors.success : AppColors.ink)),
                          ),
                  ),
                ),
                Text(status, style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: AppSpace.xs),
                AppProgressBar(
                  value: p / 100,
                  height: 4,
                  color: done ? AppColors.success : AppColors.primary,
                  track: done ? AppColors.successSoft : AppColors.track,
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
