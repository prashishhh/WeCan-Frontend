import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// A white pill above the name of a plan that says how it stands.
class PanelTag extends StatelessWidget {
  const PanelTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      decoration: BoxDecoration(
        color: colors.onFeature,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTypography.subheadline
            .withWeight(FontWeight.w600)
            .style(colors.feature),
      ),
    );
  }
}
