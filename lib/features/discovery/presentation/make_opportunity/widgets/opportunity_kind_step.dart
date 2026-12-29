import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';

/// The first question of an opportunity: what kind it is, each one in large
/// words.
class OpportunityKindStep extends StatelessWidget {
  const OpportunityKindStep({
    required this.kinds,
    required this.chosen,
    required this.message,
    required this.onTap,
    this.onRetry,
    super.key,
  });

  final List<Choice> kinds;
  final Choice? chosen;

  /// What the backend refused.
  final String? message;
  final ValueChanged<Choice> onTap;

  /// Loads the kinds again. Null unless that failed.
  final VoidCallback? onRetry;

  static const _faint = 0.62;
  static const _tick = 24.0;
  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(strings.opportunityKind),
        const SizedBox(height: AppSpacing.medium),
        if (message case final message?) PlanNotice(message),
        if (onRetry case final onRetry?) ...[
          PlanNotice(strings.homeFailedTitle),
          const SizedBox(height: AppSpacing.small),
          PageInset(
            child: WeCanButton(
              label: strings.tryAgain,
              kind: WeCanButtonKind.onFeatureQuiet,
              onPressed: onRetry,
            ),
          ),
        ],
        for (final kind in kinds)
          PageInset(
            child: Pressable(
              onTap: () {
                AppHaptics.selection();
                onTap(kind);
              },
              selected: kind.code == chosen?.code,
              radius: AppRadius.medium,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.smallMedium,
                ),
                child: Row(
                  spacing: AppSpacing.small,
                  children: [
                    Expanded(
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: _maxScale,
                        child: Text(
                          kind.name,
                          style: AppTypography.title1.style(
                            kind.code == chosen?.code
                                ? colors.onFeature
                                : colors.onFeature.withValues(alpha: _faint),
                          ),
                        ),
                      ),
                    ),
                    if (kind.code == chosen?.code)
                      AppIcon(
                        AppIcons.check,
                        size: _tick,
                        color: colors.onFeature,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
