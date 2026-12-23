import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/question_tile.dart';
import '../widgets/ui.dart';
import 'quiz.dart';

/// Saqlangan savollar: ro'yxat va ulardan mashq.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late Future<dynamic> _future = Api.instance.get('/saved/');
  bool _busy = false;

  void _reload() => setState(() {
        _future = Api.instance.get('/saved/');
      });

  Future<void> _practice() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final session = await Api.instance.post('/saved/');
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => QuizScreen(session: session)));
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
        future: _future,
        builder: (context, snap) {
          final loading = snap.connectionState != ConnectionState.done;
          final data = !loading && snap.hasData ? snap.data as Map : null;
          final items = List<Map>.from((data?['results'] as List?) ?? const []);
          return Scaffold(
            appBar: AppBar(title: const Text('Saqlangan savollar')),
            body: loading
                ? const SkeletonPage(hero: false)
                : snap.hasError
                    ? ErrorState(error: snap.error, onRetry: _reload)
                    : items.isEmpty
                        ? const EmptyState(
                            icon: Icons.bookmark_border_rounded,
                            title: 'Hali savol saqlamagansiz',
                            message: 'Mashq yoki imtihonda savol yonidagi xatchoʻp belgisini bosing.',
                          )
                        : ListView.separated(
                            padding: AppSpace.screenPadding,
                            itemCount: items.length + 1,
                            separatorBuilder: (_, __) => const SizedBox(height: AppSpace.gap),
                            itemBuilder: (_, i) => i == 0
                                ? (data!['answers_hidden'] == true
                                    ? const AnswersHiddenNote()
                                    : Text('${items.length} ta savol', style: AppText.sub))
                                : QuestionTile(key: ValueKey(items[i - 1]['question_id']), item: items[i - 1]),
                          ),
            bottomNavigationBar:
                items.isEmpty ? null : StickyActionBar(child: AppButton(label: 'Mashq qilish', loading: _busy, onPressed: _practice)),
          );
        },
      );
}
