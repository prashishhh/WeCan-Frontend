import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/section_header.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/widgets/plan_cards.dart';

/// The end of the home page: the next plan large and the later ones small,
/// or a way to find a first one.
class NextPlans extends StatelessWidget {
  const NextPlans({
    required this.plans,
    required this.suggestion,
    required this.text,
    required this.onOpen,
    super.key,
  });

  /// Soonest first.
  final List<OwnPlan> plans;

  /// Where somebody without plans can find something. Null when nothing
  /// that could help is switched on.
  final HomeSection? suggestion;
  final DiscoveryText text;
  final ValueChanged<HomeDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final hasPlans = plans.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: hasPlans ? strings.plansNext : strings.plansTitle,
          actionLabel: strings.homeSeeAll,
          actionSemanticLabel: strings.homeSeeAllOf(strings.plansTitle),
          onAction: hasPlans ? () => onOpen(const PlansDestination()) : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenEdge,
          ),
          child: hasPlans ? _plans() : _none(context),
        ),
      ],
    );
  }

  Widget _plans() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.smallMedium,
    children: [
      NextPlanCard(
        plan: plans.first,
        text: text,
        onTap: () => onOpen(PlanDestination(plans.first)),
      ),
      for (final plan in plans.skip(1))
        LaterPlanCard(
          key: ValueKey(plan.id),
          plan: plan,
          text: text,
          onTap: () => onOpen(PlanDestination(plan)),
        ),
    ],
  );

  Widget _none(BuildContext context) {
    final suggestion = this.suggestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.strings.plansNone,
          style: AppTypography.callout.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
        if (suggestion != null) ...[
          const SizedBox(height: AppSpacing.medium),
          WeCanButton(
            label: suggestion == HomeSection.places
                ? text.strings.plansFindPlace
                : text.strings.plansFind,
            kind: WeCanButtonKind.dark,
            onPressed: () => onOpen(SectionDestination(suggestion)),
          ),
        ],
      ],
    );
  }
}
