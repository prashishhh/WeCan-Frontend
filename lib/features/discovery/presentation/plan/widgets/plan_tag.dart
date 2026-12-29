import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/widgets/panel_tag.dart';

/// Says how the person stands with a plan. It never stands on a photo.
class PlanTag extends StatelessWidget {
  const PlanTag(this.label, {required this.isOnNavy, super.key});

  final String label;
  final bool isOnNavy;

  static const _inset = 6.0;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    heightFactor: 1,
    child: isOnNavy
        ? PanelTag(label)
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: AppPanelColors.of(context).tint,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.smallMedium,
                vertical: _inset,
              ),
              child: Text(
                label,
                style: AppTypography.footnote
                    .withWeight(FontWeight.w600)
                    .style(Theme.of(context).colorScheme.primary),
              ),
            ),
          ),
  );
}
