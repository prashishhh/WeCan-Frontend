import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The first step of "I'm free": what the person feels like, in their own
/// words and as large as others will read them.
class StartWordsStep extends StatelessWidget {
  const StartWordsStep({
    required this.note,
    required this.noteError,
    required this.categories,
    required this.category,
    required this.intents,
    required this.onNoteChanged,
    required this.onCategory,
    required this.onIntent,
    required this.onBack,
    required this.onNext,
    super.key,
  });

  final TextEditingController note;
  final String? noteError;
  final List<Choice> categories;

  /// The code of the chosen one, or null for anything.
  final String? category;
  final Set<NowIntent> intents;
  final VoidCallback onNoteChanged;

  /// Called for every tap, also on the chosen one.
  final ValueChanged<String> onCategory;
  final ValueChanged<NowIntent> onIntent;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return QuestionLayout(
      isFirst: true,
      onBack: onBack,
      onNext: intents.isEmpty ? null : onNext,
      children: [
        PageInset(
          child: NoteField(
            controller: note,
            enabled: true,
            error: noteError,
            onChanged: onNoteChanged,
            hint: strings.nowNoteQuestion,
            help: strings.nowNoteHelp,
            look: NoteLook.headline,
          ),
        ),
        if (categories.isNotEmpty) ...[
          QuestionTitle(strings.nowCategories, hint: strings.nowOptional),
          ChoiceChips(
            label: strings.nowCategories,
            options: [for (final one in categories) (one.code, one.name)],
            chosen: category,
            onTap: onCategory,
            onPanel: true,
          ),
        ],
        QuestionTitle(
          strings.nowIntentsTitle,
          hint: intents.isEmpty ? strings.nowIntentsHint : null,
        ),
        PageInset(
          child: Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              for (final intent in NowIntent.values)
                WordChip(
                  label: strings.nowIntent(intent.name),
                  isChosen: intents.contains(intent),
                  onPanel: true,
                  onTap: () => onIntent(intent),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
