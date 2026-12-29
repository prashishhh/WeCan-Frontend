import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/questions/question_row.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The third question of an opportunity: where people meet, and what they
/// should be good at.
class OpportunityWhereStep extends StatelessWidget {
  const OpportunityWhereStep({
    required this.form,
    required this.message,
    required this.onChanged,
    required this.onArea,
    required this.onSkills,
    super.key,
  });

  final OpportunityForm form;

  /// What the backend refused.
  final String? message;
  final ValueChanged<OpportunityForm> onChanged;
  final VoidCallback onArea;
  final VoidCallback onSkills;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(strings.opportunityMeet),
        const SizedBox(height: AppSpacing.medium),
        PageInset(
          child: Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              for (final one in WorkArrangement.values)
                WordChip(
                  label: strings.opportunityArrangement(one.name),
                  isChosen: form.arrangement == one,
                  onPanel: true,
                  onTap: () => onChanged(
                    form.copyWith(
                      arrangement: one,
                      // Only online has no place unless one is chosen.
                      area: one.needsArea ? null : (value: null),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        QuestionRow(
          label: strings.nowArea,
          value:
              form.area?.name ??
              (form.arrangement.needsArea
                  ? strings.areaTitle
                  : strings.opportunityAnywhere),
          onTap: onArea,
        ),
        if (message case final message?) PlanNotice(message),
        QuestionTitle(strings.opportunityGoodAt, hint: strings.nowOptional),
        PageInset(
          child: Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              for (final skill in form.skills)
                WordChip(
                  label: skill.name,
                  isChosen: true,
                  onPanel: true,
                  onTap: () => onChanged(
                    form.copyWith(
                      skills: [
                        for (final one in form.skills)
                          if (one.code != skill.code) one,
                      ],
                    ),
                  ),
                ),
              if (form.skills.length < OpportunityLimits.skills)
                WordChip(
                  label: strings.opportunityAddSkill,
                  isChosen: false,
                  onPanel: true,
                  onTap: onSkills,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        StepHelp(strings.opportunityGoodAtHelp),
      ],
    );
  }
}
