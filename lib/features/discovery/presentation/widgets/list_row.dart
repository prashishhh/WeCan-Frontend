import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// One row of a long list: a small picture, a name, a line or two about it,
/// and a thin line below.
class ListRow extends StatelessWidget {
  const ListRow({
    required this.leading,
    required this.title,
    required this.detail,
    required this.onTap,
    this.trailing,
    super.key,
  });

  /// Decorative: the words beside it say the same.
  final Widget leading;
  final String title;
  final String detail;

  /// Shown at the end instead of the arrow.
  final Widget? trailing;
  final VoidCallback onTap;

  /// The width and height of the picture.
  static const picture = 52.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
          child: Row(
            spacing: AppSpacing.smallMedium,
            children: [
              ExcludeSemantics(child: leading),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline.style(scheme.onSurface),
                    ),
                    Text(
                      detail,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadline.style(secondary),
                    ),
                  ],
                ),
              ),
              trailing == null
                  ? AppIcon(AppIcons.chevronRight, size: 16, color: secondary)
                  : ExcludeSemantics(child: trailing),
            ],
          ),
        ),
      ),
    );
  }
}
