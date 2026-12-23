import 'package:flutter/material.dart';

import '../theme.dart';
import 'question_actions.dart';
import 'ui.dart';

/// Qidiruv va saqlanganlar ro'yxatidagi savol: bosilganda rasm, variantlar va izoh ochiladi.
/// Imtihon ketayotganda server to'g'ri javobni yubormaydi — variantlar belgisiz chiqadi.
class QuestionTile extends StatefulWidget {
  const QuestionTile({super.key, required this.item, this.onChanged});
  final Map item;
  final VoidCallback? onChanged;

  @override
  State<QuestionTile> createState() => _QuestionTileState();
}

class _QuestionTileState extends State<QuestionTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final correct = item['correct_answer_id'];
    final image = item['image'] as String?;
    final explanation = (item['explanation'] as String?) ?? '';
    return AppCard(
      onTap: () => setState(() => _open = !_open),
      padding: const EdgeInsets.fromLTRB(AppSpace.cardPad, AppSpace.xs, AppSpace.xs, AppSpace.cardPad),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('${item['topic']} · ID ${item['question_id']}', style: AppText.sub)),
          QuestionActions(item: item, onChanged: widget.onChanged),
        ]),
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.md),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(item['text'] as String, style: AppText.bodyMd.w(FontWeight.w500)),
            const SizedBox(height: AppSpace.sm),
            if (!_open)
              Text(correct == null ? 'Variantlarni koʻrish' : 'Javobni koʻrish', style: AppText.label.c(AppColors.primaryText))
            else ...[
              if (image != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.md),
                  child: ClipRRect(
                    borderRadius: AppRadius.rMd,
                    child: Image.network(
                      image,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Text('Rasm yuklanmadi', style: AppText.bodySm.c(AppColors.ink3)),
                    ),
                  ),
                ),
              for (final a in item['answers'] as List)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(
                      a['id'] == correct ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      size: AppIcon.sm,
                      color: a['id'] == correct ? AppColors.success : AppColors.ink4,
                      semanticLabel: a['id'] == correct ? 'Toʻgʻri javob' : null,
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Text(
                        a['text'] as String,
                        style: a['id'] == correct ? AppText.bodySm.w(FontWeight.w700).c(AppColors.success) : AppText.bodySm.c(AppColors.ink2),
                      ),
                    ),
                  ]),
                ),
              if (explanation.isNotEmpty) ...[
                const SizedBox(height: AppSpace.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpace.md),
                  decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: AppRadius.rMd),
                  child: Text(explanation, style: AppText.bodySm.c(AppColors.onPrimarySoft)),
                ),
              ],
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Imtihon ketayotganda ro'yxat tepasidagi eslatma.
class AnswersHiddenNote extends StatelessWidget {
  const AnswersHiddenNote({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.warningSoft,
        child: Text('Imtihon ketmoqda: toʻgʻri javob va izohlar imtihon yakunlangach koʻrinadi.', style: AppText.bodySm),
      );
}
