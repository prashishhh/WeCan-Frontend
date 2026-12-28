import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// One word that can be chosen, in a `ChoiceChips` row or among others that
/// can be chosen together with it.
class WordChip extends StatelessWidget {
  const WordChip({
    required this.label,
    required this.isChosen,
    required this.onTap,
    this.onPanel = false,
    this.onSheet = false,
    super.key,
  });

  final String label;
  final bool isChosen;

  /// Whether it stands on the navy panel, where it is a little larger, or
  /// else on the plain page.
  final bool onPanel;

  /// Whether it stands on a sheet, which has the colour of a chip in dark
  /// mode.
  final bool onSheet;
  final VoidCallback onTap;

  /// On the page a chip looks smaller than the area that reacts to a tap.
  static const _pageHeight = 40.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final (fill, chosenFill, word, chosenWord) = onPanel
        ? (
            colors.featureTrack,
            colors.onFeature,
            colors.onFeature,
            colors.feature,
          )
        : (
            onSheet ? scheme.surfaceContainerHighest : colors.card,
            scheme.onSurface,
            scheme.onSurface,
            scheme.surface,
          );
    final height = onPanel ? AppSpacing.minTapTarget : _pageHeight;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      radius: AppRadius.pill,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: (AppSpacing.minTapTarget - height) / 2,
        ),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.small,
          ),
          decoration: ShapeDecoration(
            color: isChosen ? chosenFill : fill,
            shape: const StadiumBorder(),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(isChosen ? chosenWord : word),
            ),
          ),
        ),
      ),
    );
  }
}
