import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_choices.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';

/// The last question of an opportunity: how long people can apply, and
/// whether a community shows it.
class OpportunityUntilStep extends StatelessWidget {
  const OpportunityUntilStep({
    required this.form,
    required this.communities,
    required this.lastDay,
    required this.message,
    required this.text,
    required this.onChanged,
    required this.onDay,
    super.key,
  });

  final OpportunityForm form;

  /// Those the person is in.
  final List<PlanLink> communities;

  /// The furthest day that can be chosen, as a date in Nepal.
  final DateTime lastDay;

  /// What has to be corrected.
  final String? message;
  final DiscoveryText text;
  final ValueChanged<OpportunityForm> onChanged;
  final VoidCallback onDay;

  static const _maxScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final deadline = form.deadline;
    final community = form.community;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(strings.opportunityUntil),
        const SizedBox(height: AppSpacing.medium),
        PageInset(
          child: Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              WordChip(
                label: strings.opportunitySixtyDays,
                isChosen: deadline == null,
                onPanel: true,
                onTap: () => onChanged(form.copyWith(deadline: (value: null))),
              ),
              WordChip(
                label: strings.opportunityChooseDay,
                isChosen: deadline != null,
                onPanel: true,
                onTap: onDay,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        PageInset(child: _day(context, deadline)),
        const SizedBox(height: AppSpacing.small),
        StepHelp(
          deadline == null
              ? strings.opportunitySixtyDaysHelp
              : strings.opportunityDayHelp(text.date(lastDay)),
        ),
        if (message case final message?) PlanNotice(message),
        if (communities.isNotEmpty || community != null) ...[
          const SizedBox(height: AppSpacing.small),
          PlanChoices<String?>(
            question: strings.opportunityInCommunity,
            hint: strings.nowOptional,
            options: [
              (null, strings.opportunityNoCommunity),
              for (final one in {...communities, ?community})
                (one.id, one.name),
            ],
            chosen: community?.id,
            onTap: (id) => onChanged(
              form.copyWith(
                community: (
                  value: {
                    ...communities,
                    ?community,
                  }.where((one) => one.id == id).firstOrNull,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          StepHelp(strings.opportunityCommunityHelp),
        ],
      ],
    );
  }

  Widget _day(BuildContext context, DateTime? deadline) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final (large, small) = deadline == null
        ? (strings.opportunitySixtyDays, strings.opportunitySixtyDaysFrom)
        : (text.dayName(deadline), text.date(deadline));
    final words = MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              large,
              style: AppTypography.day.style(
                deadline == null ? colors.onFeature : colors.onFeatureSecondary,
              ),
            ),
          ),
          Text(
            small,
            style: deadline == null
                ? AppTypography.title1.style(colors.onFeatureSecondary)
                : AppTypography.dial.style(colors.onFeature),
          ),
        ],
      ),
    );
    return deadline == null
        ? MergeSemantics(child: words)
        : Pressable(onTap: onDay, radius: AppRadius.medium, child: words);
  }
}
