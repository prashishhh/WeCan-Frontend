import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// Something with a name, how it stands, and at most one control on the
/// right, such as a `PillButton` or a switch.
class ActionRow extends StatelessWidget {
  const ActionRow({
    required this.title,
    this.line,
    this.leading,
    this.trailing,
    super.key,
  });

  final String title;
  final String? line;
  final Widget? leading;
  final Widget? trailing;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final line = this.line;
    return PageInset(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            ?leading,
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.extraSmall / 2,
                  children: [
                    Text(
                      title,
                      style: AppTypography.title3.style(
                        Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (line != null)
                      Text(
                        line,
                        style: AppTypography.subheadline.style(
                          AppPanelColors.of(context).secondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
