import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/question_tile.dart';
import '../widgets/ui.dart';

/// Savol qidirish: savol/javob matni yoki ID bo'yicha (yozish to'xtagach so'rov yuboriladi).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  Timer? _debounce;
  Map? _data;
  Object? _error;
  bool _loading = false;
  int _request = 0; // eskirgan javob yangisining ustiga yozilmasin

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _search);
  }

  Future<void> _search() async {
    _debounce?.cancel();
    final q = _query.text.trim();
    final id = ++_request;
    if (q.isEmpty) {
      setState(() {
        _data = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await Api.instance.get('/questions/search/?q=${Uri.encodeQueryComponent(q)}');
      if (!mounted || id != _request) return;
      setState(() => _data = data as Map);
    } catch (e) {
      if (!mounted || id != _request) return;
      if (e is ApiException && e.unauthorized) {
        showError(context, e);
        return;
      }
      setState(() => _error = e);
    } finally {
      if (mounted && id == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = List<Map>.from((_data?['results'] as List?) ?? const []);
    final total = _data?['total'] as int? ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Savol qidirish')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.sm),
          child: TextField(
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _changed,
            onSubmitted: (_) => _search(),
            decoration: const InputDecoration(hintText: 'Masalan: quvib oʻtish', prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        SizedBox(height: 4, child: _loading ? const LinearProgressIndicator(minHeight: 4) : null),
        Expanded(
          child: _error != null
              ? ErrorState(error: _error, onRetry: _search)
              : _data == null
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.xl),
                        child: Text('Savol yoki javobdagi soʻzni, yoki savol ID raqamini yozing.', textAlign: TextAlign.center, style: AppText.sub),
                      ),
                    )
                  : items.isEmpty
                      ? const EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Hech narsa topilmadi',
                          message: 'Kamida 2 ta harf yozing yoki boshqa soʻz bilan urinib koʻring.',
                        )
                      : ListView.separated(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
                          itemCount: items.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: AppSpace.gap),
                          itemBuilder: (_, i) => i > 0
                              ? QuestionTile(key: ValueKey(items[i - 1]['question_id']), item: items[i - 1])
                              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Text(
                                    total > items.length ? '$total ta savol topildi, birinchi ${items.length} tasi' : '$total ta savol topildi',
                                    style: AppText.sub,
                                  ),
                                  if (_data!['answers_hidden'] == true) ...[const SizedBox(height: AppSpace.sm), const AnswersHiddenNote()],
                                ]),
                        ),
        ),
      ]),
    );
  }
}
