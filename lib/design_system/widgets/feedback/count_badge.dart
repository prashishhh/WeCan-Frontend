import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// A small count on the corner of a button. Decorative: the button's label
/// says the same for screen readers.
class CountBadge extends StatelessWidget {
  const CountBadge({required this.text, super.key});

  final String text;

  /// It does not grow with the text size, as on the phone's own icons.
  static const _size = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.badge,
          shape: StadiumBorder(
            side: BorderSide(
              color: Theme.of(context).colorScheme.surface,
              width: 2,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: _size,
            minHeight: _size,
            maxHeight: _size,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.extraSmall + 1,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                text,
                textScaler: TextScaler.noScaling,
                style: AppTypography.caption2
                    .withWeight(FontWeight.w700)
                    .style(colors.onBadge),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
