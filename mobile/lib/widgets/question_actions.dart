import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import 'common.dart';
import 'ui.dart';

/// Savol amallari: saqlash (xatcho'p) va xato haqida xabar. Test ekrani, qidiruv va saqlanganlarda bir xil.
/// `item['is_saved']` shu yerda yangilanadi.
class QuestionActions extends StatefulWidget {
  const QuestionActions({super.key, required this.item, this.onChanged});
  final Map item;
  final VoidCallback? onChanged;

  @override
  State<QuestionActions> createState() => _QuestionActionsState();
}

class _QuestionActionsState extends State<QuestionActions> {
  bool _busy = false;

  Future<void> _toggle() async {
    final item = widget.item;
    final saved = item['is_saved'] != true;
    setState(() => _busy = true);
    try {
      await Api.instance.post('/questions/${item['question_id']}/save/', {'saved': saved});
      item['is_saved'] = saved;
      if (!mounted) return;
      showNote(context, saved ? 'Savol saqlandi.' : 'Saqlanganlardan olib tashlandi.');
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _report() async {
    final ok = await showAppSheet<bool>(
      context,
      title: 'Savolda xato bormi?',
      message: 'Xabaringizni administrator koʻrib chiqadi.',
      builder: (_) => _ReportForm(questionId: widget.item['question_id'] as int),
    );
    if (ok == true && mounted) showNote(context, 'Rahmat, xabaringiz yuborildi.');
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.item['is_saved'] == true;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: saved ? 'Saqlanganlardan olib tashlash' : 'Savolni saqlash',
        isSelected: saved,
        onPressed: _busy ? null : _toggle,
        color: saved ? AppColors.primaryText : AppColors.ink3,
        icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
      ),
      IconButton(
        tooltip: 'Xato haqida xabar berish',
        onPressed: _report,
        color: AppColors.ink3,
        icon: const Icon(Icons.outlined_flag_rounded),
      ),
    ]);
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm({required this.questionId});
  final int questionId;

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  // Serverdagi QuestionReport.REASON_CHOICES bilan bir xil
  static const _reasons = {
    'answer': 'Toʻgʻri javob xato belgilangan',
    'image': 'Rasm savolga mos emas',
    'text': 'Matnda xato bor',
    'explanation': 'Izoh tushunarsiz yoki xato',
    'other': 'Boshqa',
  };
  final _comment = TextEditingController();
  String? _reason;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_reason == null) {
      setState(() => _error = 'Xabar sababini tanlang.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.instance.post('/questions/${widget.questionId}/report/', {'reason': _reason, 'comment': _comment.text});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Flexible(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final e in _reasons.entries)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: _reason == e.key,
                child: InkWell(
                  borderRadius: AppRadius.rSm,
                  onTap: () => setState(() => _reason = e.key),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(children: [
                      Icon(
                        _reason == e.key ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                        color: _reason == e.key ? AppColors.primaryText : AppColors.ink3,
                      ),
                      const SizedBox(width: AppSpace.md),
                      Expanded(child: Text(e.value, style: AppText.bodyMd)),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: AppSpace.md),
            TextField(
              controller: _comment,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Qoʻshimcha izoh'),
            ),
            if (_error != null) ...[const SizedBox(height: AppSpace.md), FormErrorBanner(_error!)],
            const SizedBox(height: AppSpace.lg),
            AppButton(label: 'Yuborish', loading: _busy, onPressed: _submit),
          ]),
        ),
      );
}
