import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Yo'l belgilari ma'lumotnomasi: guruhlar, raqam yoki nom bo'yicha qidiruv, katta rasm va izoh.
class SignsScreen extends StatefulWidget {
  const SignsScreen({super.key});

  @override
  State<SignsScreen> createState() => _SignsScreenState();
}

class _SignsScreenState extends State<SignsScreen> {
  late Future<dynamic> _future = Api.instance.get('/signs/');
  final _query = TextEditingController();
  final _scroll = ScrollController();
  String? _group; // null — hammasi
  bool _starting = false;

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _future = Api.instance.get('/signs/');
      });

  void _changed(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _practice(String slug) async {
    if (_starting) return;
    setState(() => _starting = true);
    await startPractice(context, slug, kind: 'themes');
    if (mounted) setState(() => _starting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yoʻl belgilari')),
      body: FutureBuilder<dynamic>(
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
          return _content(snap.data as Map);
        },
      ),
    );
  }

  Widget _content(Map data) {
    final groups = List<Map>.from(data['groups'] as List);
    final words = normalizeSignQuery(_query.text);
    final rows = <Object>[]; // String — guruh izohi (sarlavha bilan), Map — belgi
    for (final g in groups) {
      if (_group != null && g['slug'] != _group) continue;
      final signs = [
        for (final s in List<Map>.from(g['signs'] as List))
          if (signMatches(s['search'] as String, words)) s,
      ];
      if (signs.isEmpty) continue;
      rows.add(_GroupHead(name: g['name'] as String, summary: words.isEmpty ? g['summary'] as String : null));
      rows.addAll(signs);
    }
    final practice = data['practice_theme'] as String?;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.sm),
        child: TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: (_) => _changed(() {}),
          decoration: const InputDecoration(hintText: 'Raqam yoki nom: 3.27, burilish', prefixIcon: Icon(Icons.search_rounded)),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: Row(children: [
          for (final (slug, label) in [(null, 'Hammasi'), for (final g in groups) (g['slug'] as String, g['short'] as String)])
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.sm),
              child: ChoiceChip(label: Text(label), selected: _group == slug, showCheckmark: false, onSelected: (_) => _changed(() => _group = slug)),
            ),
        ]),
      ),
      Expanded(
        child: rows.isEmpty
            ? const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Bunday belgi topilmadi',
                message: 'Raqamini (masalan 3.27) yoki nomidagi bitta soʻzni yozib koʻring.',
              )
            : ListView.separated(
                controller: _scroll,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
                itemCount: rows.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpace.gap),
                itemBuilder: (_, i) {
                  if (i == rows.length) {
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (practice != null)
                        FilledButton(
                          onPressed: _starting ? null : () => _practice(practice),
                          child: Text(_starting ? 'Ochilmoqda…' : 'Belgilar boʻyicha mashq'),
                        ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => SignCreditsScreen(credits: List<Map>.from(data['credits'] as List))),
                        ),
                        child: const Text('Rasmlar manbasi'),
                      ),
                    ]);
                  }
                  final row = rows[i];
                  return row is Map ? _SignCard(sign: row) : row as Widget;
                },
              ),
      ),
    ]);
  }
}

/// Qidiruv so'zlari: kichik harf, tutuq belgilarisiz (serverdagi `search_text` bilan bir xil).
List<String> normalizeSignQuery(String query) =>
    query.toLowerCase().replaceAll(RegExp("[ʻʼ‘’'`´]"), '').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// Raqam so'z boshidan mos kelishi kerak: "3.2" — 3.2 va 3.20, lekin 5.13.2 emas.
bool signMatches(String text, List<String> words) =>
    words.every((w) => RegExp(r'^\d').hasMatch(w) ? ' $text'.contains(' $w') : text.contains(w));

class _GroupHead extends StatelessWidget {
  const _GroupHead({required this.name, this.summary});
  final String name;
  final String? summary;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: AppText.h2),
          if (summary != null) ...[const SizedBox(height: AppSpace.xs), Text(summary!, style: AppText.sub)],
        ]),
      );
}

class _SignImage extends StatelessWidget {
  const _SignImage({required this.url, required this.width, required this.height});
  final String url;
  final double width, height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => Icon(Icons.image_not_supported_outlined, color: AppColors.ink4),
        ),
      );
}

class _SignCard extends StatelessWidget {
  const _SignCard({required this.sign});
  final Map sign;

  @override
  Widget build(BuildContext context) {
    final images = List<Map>.from(sign['images'] as List);
    return Semantics(
      button: true,
      child: AppCard(
        onTap: () => _showSign(context, sign),
        child: Row(children: [
          _SignImage(url: images.first['url'] as String, width: 72, height: 72),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sign['code'] as String, style: AppText.label.c(AppColors.primaryText)),
              Text(sign['name'] as String, style: AppText.bodyMd.w(FontWeight.w700)),
              if (images.length > 1) Text('${images.length} xil koʻrinish', style: AppText.sub),
            ]),
          ),
        ]),
      ),
    );
  }
}

void _showSign(BuildContext context, Map sign) {
  final images = List<Map>.from(sign['images'] as List);
  final many = images.length > 1;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.lg,
            runSpacing: AppSpace.lg,
            children: [
              for (final i in images)
                Column(mainAxisSize: MainAxisSize.min, children: [
                  _SignImage(url: i['url'] as String, width: many ? 120 : 220, height: many ? 110 : 200),
                  if (many) Text(i['code'] as String, style: AppText.sub),
                ]),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Text(sign['code'] as String, style: AppText.label.c(AppColors.primaryText)),
          Text(sign['name'] as String, style: AppText.h2),
          const SizedBox(height: AppSpace.sm),
          Text(sign['text'] as String, style: AppText.bodyMd),
        ]),
      ),
    ),
  );
}

/// Belgi rasmlari mualliflari va litsenziyalari (CC BY-SA talabi).
class SignCreditsScreen extends StatelessWidget {
  const SignCreditsScreen({super.key, required this.credits});
  final List<Map> credits;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Rasmlar manbasi')),
        body: ListView.separated(
          padding: AppSpace.screenPadding,
          itemCount: credits.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpace.md),
          itemBuilder: (_, i) {
            if (i == 0) {
              return Text(
                'Rasmlarning koʻpi Wikimedia Commons’dan olingan va WebP formatiga oʻtkazilgan. CC BY-SA litsenziyali rasmlar va ular asosida chizilganlari oʻsha litsenziya bilan tarqatiladi.',
                style: AppText.sub,
              );
            }
            final c = credits[i - 1];
            final url = c['url'] as String? ?? '', license = c['license_url'] as String? ?? '';
            return SelectableText(
              ['${c['code']} — ${c['title']}', '${c['author']} · ${c['license']}', if (url.isNotEmpty) url, if (license.isNotEmpty) license].join('\n'),
              style: AppText.bodySm,
            );
          },
        ),
      );
}
