import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_choices.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// The first question of a plan: its title and words, as large as others
/// will read them, and its kind.
class WhatStep extends StatelessWidget {
  const WhatStep({
    required this.form,
    required this.title,
    required this.description,
    required this.categories,
    required this.refusal,
    required this.onChanged,
    this.onRetryCategories,
    super.key,
  });

  final PlanForm form;
  final TextEditingController title;
  final TextEditingController description;
  final List<Choice> categories;

  /// What the backend refused on this step.
  final PlanRefusal? refusal;
  final ValueChanged<PlanForm> onChanged;

  /// Loads the kinds again. Null unless that failed, because a plan needs
  /// one.
  final VoidCallback? onRetryCategories;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final refusal = this.refusal;
    String? about(String field) =>
        refusal?.field == field ? refusal?.message : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionInset(
          child: NoteField(
            controller: title,
            enabled: true,
            error: about('title'),
            onChanged: () => onChanged(form.copyWith(title: title.text)),
            hint: strings.makePlanTitleHint,
            help: strings.makePlanTitleHelp,
            look: NoteLook.headline,
            limit: PlanLimits.title,
            isOneLine: true,
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        QuestionInset(
          child: NoteField(
            controller: description,
            enabled: true,
            error: about('description'),
            onChanged: () =>
                onChanged(form.copyWith(description: description.text)),
            hint: strings.makePlanWordsHint,
            help: strings.makePlanWordsHelp,
            look: NoteLook.words,
            limit: form.limits.description,
          ),
        ),
        if (onRetryCategories case final onRetry?) ...[
          PlanNotice(strings.homeFailedTitle),
          const SizedBox(height: AppSpacing.small),
          QuestionInset(
            child: WeCanButton(
              label: strings.tryAgain,
              kind: WeCanButtonKind.onFeatureQuiet,
              onPressed: onRetry,
            ),
          ),
        ] else
          PlanChoices<String?>(
            question: strings.makePlanCategory,
            options: [for (final one in categories) (one.code, one.name)],
            chosen: form.category,
            onTap: (code) => onChanged(form.copyWith(category: code)),
          ),
        if (about('category') case final message?) PlanNotice(message),
      ],
    );
  }
}
