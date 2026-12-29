import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// A small underlined link, such as a credit.
class SmallLink extends StatelessWidget {
  const SmallLink({
    required this.label,
    required this.onTap,
    this.onPanel = true,
    super.key,
  });

  final String label;

  /// Null while it cannot be used.
  final VoidCallback? onTap;

  /// Whether it stands on the navy panel, or else on the plain page.
  final bool onPanel;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final color = onPanel ? colors.onFeatureSecondary : colors.secondary;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.footnote
              .style(color)
              .copyWith(
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
        ),
      ),
    );
  }
}
