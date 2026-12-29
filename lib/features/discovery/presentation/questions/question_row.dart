import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// An answer on a midnight page that is chosen somewhere else, such as the
/// area. A tap opens the choices.
class QuestionRow extends StatelessWidget {
  const QuestionRow({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  static const _chevron = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return PageInset(
      child: Pressable(
        onTap: onTap,
        radius: AppRadius.medium,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: LayoutBuilder(
            builder: (context, space) => Row(
              spacing: AppSpacing.small,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: space.maxWidth / 2),
                  child: Text(
                    label,
                    style: AppTypography.title3.style(colors.onFeature),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: AppTypography.headline.style(colors.onFeature),
                  ),
                ),
                AppIcon(
                  AppIcons.chevronDown,
                  size: _chevron,
                  color: colors.onFeatureSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
