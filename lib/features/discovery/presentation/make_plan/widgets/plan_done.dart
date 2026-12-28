import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// Says what happens to a plan once it was published.
class PlanDone extends StatelessWidget {
  const PlanDone({
    required this.form,
    required this.status,
    required this.isSoon,
    required this.onSee,
    required this.onClose,
    super.key,
  });

  final PlanForm form;

  /// Published, or waiting for the team.
  final PlanStatus status;

  /// Whether it starts before the team is sure to be done.
  final bool isSoon;
  final VoidCallback onSee;
  final VoidCallback onClose;

  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final isActivity = form.type == PlanType.activity;
    final waits = status == PlanStatus.waitingForCheck;
    final (title, body) = waits
        ? (strings.makePlanChecking, strings.makePlanCheckingBody)
        : isActivity
        ? (
            strings.makePlanOn,
            form.visibility == PlanVisibility.invited
                ? strings.makePlanOnInvited
                : strings.makePlanOnBody,
          )
        : (strings.makePlanEventOn, strings.makePlanEventOnBody);
    return QuestionLayout(
      isFirst: true,
      onBack: onClose,
      nextLabel: isActivity
          ? strings.makePlanSeePlan
          : strings.makePlanSeeEvent,
      onNext: onSee,
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height / 6),
        QuestionInset(
          child: Semantics(
            liveRegion: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxTitleScale,
              child: Text(
                title,
                style: AppTypography.display.style(colors.onFeature),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        QuestionInset(
          child: Text(
            body,
            style: AppTypography.body.style(colors.onFeatureSecondary),
          ),
        ),
        if (waits && isSoon) ...[
          const SizedBox(height: AppSpacing.medium),
          QuestionInset(
            child: Text(
              strings.makePlanCheckingSoon,
              style: AppTypography.body.style(colors.onFeature),
            ),
          ),
        ],
      ],
    );
  }
}
