import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/plan_people/invite_people.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// Says what happens to a plan once it was published. The host of an
/// activity can invite people right here.
class PlanDone extends StatelessWidget {
  const PlanDone({
    required this.plan,
    required this.status,
    required this.isSoon,
    required this.onSee,
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final ItemRef plan;

  /// Published, or waiting for the team.
  final PlanStatus status;

  /// Whether it starts before the team is sure to be done.
  final bool isSoon;
  final VoidCallback onSee;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) => plan.type == ItemType.activity
      ? _activity(AppLocalizations.of(context))
      : _event(context);

  Widget _activity(AppLocalizations strings) => InvitePeople(
    plan: plan,
    bar: PlanToolbar(onClose: onClose),
    headline: strings.makePlanOn,
    line: strings.makePlanBring,
    button: (label: strings.makePlanSeePlan, onTap: onSee),
    onOpen: onOpen,
    onSessionEnded: onSessionEnded,
  );

  Widget _event(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final waits = status == PlanStatus.waitingForCheck;
    final (title, body) = waits
        ? (strings.makePlanChecking, strings.makePlanCheckingBody)
        : (strings.makePlanEventOn, strings.makePlanEventOnBody);
    return QuestionLayout(
      isFirst: true,
      onBack: onClose,
      nextLabel: strings.makePlanSeeEvent,
      onNext: onSee,
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height / 6),
        PageInset(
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
        PageInset(
          child: Text(
            body,
            style: AppTypography.body.style(colors.onFeatureSecondary),
          ),
        ),
        if (waits && isSoon) ...[
          const SizedBox(height: AppSpacing.medium),
          PageInset(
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
