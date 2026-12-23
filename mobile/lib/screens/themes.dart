import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Mavzular yorlig'i: har mavzuda yechilgan savollar va mashqni boshlash.
class ThemesTab extends StatefulWidget {
  const ThemesTab({super.key});

  @override
  State<ThemesTab> createState() => _ThemesTabState();
}

class _ThemesTabState extends State<ThemesTab> with AutomaticKeepAliveClientMixin {
  late Future<dynamic> _future = Api.instance.get('/themes/');
  String? _opening; // ochilayotgan mavzu (kartada spinner)

  @override
  bool get wantKeepAlive => true;

  void _reload() => setState(() {
        _future = Api.instance.get('/themes/');
      });

  Future<void> _open(String slug) async {
    if (_opening != null) return;
    setState(() => _opening = slug);
    await startPractice(context, slug, kind: 'themes');
    if (!mounted) return;
    setState(() => _opening = null);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const SkeletonPage(hero: false, cards: 5);
        if (snap.hasError) {
          final e = snap.error;
          if (e is ApiException && e.unauthorized) {
            WidgetsBinding.instance.addPostFrameCallback((_) => showError(context, e));
          }
          return ErrorState(error: e, onRetry: _reload);
        }
        final themes = List<Map>.from(snap.data as List);
        if (themes.isEmpty) {
          return EmptyState(
            icon: Icons.category_outlined,
            title: 'Mavzular hali tayyor emas',
            message: 'Hozircha biletlar boʻyicha mashq qiling.',
            actionLabel: 'Yangilash',
            onAction: _reload,
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: AppSpace.screenPadding,
            itemCount: themes.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpace.gap),
            itemBuilder: (_, i) => i == 0
                ? Text('Har safar 20 tagacha savol, avval hali toʻgʻri yechmaganlaringiz.', style: AppText.sub)
                : _ThemeCard(
                    theme: themes[i - 1],
                    loading: _opening == themes[i - 1]['slug'],
                    onTap: () => _open(themes[i - 1]['slug'] as String),
                  ),
          ),
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme, required this.loading, required this.onTap});
  final Map theme;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = theme['progress'] as int;
    return Semantics(
      button: true,
      child: AppCard(
        onTap: loading ? null : onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(theme['name'] as String, style: AppText.h3)),
            const SizedBox(width: AppSpace.sm),
            SizedBox(
              width: AppIcon.sm,
              height: AppIcon.sm,
              child: loading
                  ? const CircularProgressIndicator(strokeWidth: 2.5)
                  : Icon(Icons.chevron_right_rounded, size: AppIcon.sm, color: AppColors.ink4),
            ),
          ]),
          const SizedBox(height: AppSpace.sm),
          Text('${theme['solved']} / ${theme['question_count']} savol · $p%', style: AppText.sub),
          const SizedBox(height: AppSpace.sm),
          AppProgressBar(value: p / 100, height: 4),
        ]),
      ),
    );
  }
}
