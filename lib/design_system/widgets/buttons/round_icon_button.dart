import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/count_badge.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// A round icon button on the quiet card colour, for headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    super.key,
  });

  final AppIcons icon;

  /// Read aloud by screen readers. It should include what [badge] says.
  final String label;
  final VoidCallback onTap;

  /// A short count on the upper corner.
  final String? badge;

  static const diameter = 44.0;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return Pressable(
      onTap: onTap,
      label: label,
      radius: AppSpacing.minTapTarget,
      child: SizedBox.square(
        dimension: AppSpacing.minTapTarget,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppPanelColors.of(context).card,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: diameter,
                  child: Center(child: AppIcon(icon, size: 22)),
                ),
              ),
              if (badge != null)
                PositionedDirectional(
                  top: -3,
                  // Grows to the left, so a long count stays on the button.
                  end: -2,
                  child: CountBadge(text: badge),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
