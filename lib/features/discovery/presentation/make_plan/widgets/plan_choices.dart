import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// A question of which one answer is chosen, with all answers in sight.
class PlanChoices<T> extends StatelessWidget {
  const PlanChoices({
    required this.question,
    required this.options,
    required this.chosen,
    required this.onTap,
    this.hint,
    super.key,
  });

  final String question;
  final String? hint;

  /// Each answer with its words.
  final List<(T, String)> options;
  final T chosen;
  final ValueChanged<T> onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      QuestionTitle(question, hint: hint),
      QuestionInset(
        child: Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            for (final (value, label) in options)
              WordChip(
                label: label,
                isChosen: value == chosen,
                onPanel: true,
                onTap: () => onTap(value),
              ),
          ],
        ),
      ),
    ],
  );
}
