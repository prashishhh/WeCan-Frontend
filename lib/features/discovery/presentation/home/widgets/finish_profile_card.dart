import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// Says how many answers the profile still needs, with one bar for each of
/// its steps. Shown only while something is missing.
class FinishProfileCard extends StatelessWidget {
  const FinishProfileCard({
    required this.missing,
    required this.onTap,
    super.key,
  });

  final List<ProfileStep> missing;
  final VoidCallback onTap;

  static const _barHeight = 4.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final done = ProfileStep.values.length - missing.length;
    return Pressable(
      onTap: onTap,
      radius: AppRadius.card,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.medium),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.profileFinish,
                    style: AppTypography.callout
                        .withWeight(FontWeight.w600)
                        .style(scheme.onSurface),
                  ),
                  Text(
                    strings.profileStepsLeft(missing.length),
                    style: AppTypography.subheadline.style(colors.secondary),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Row(
                    spacing: AppSpacing.extraSmall,
                    children: [
                      for (
                        var step = 0;
                        step < ProfileStep.values.length;
                        step++
                      )
                        Expanded(
                          child: SizedBox(
                            height: _barHeight,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: step < done
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            AppIcon(AppIcons.chevronRight, size: 16, color: colors.secondary),
          ],
        ),
      ),
    );
  }
}
