import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/area.dart';

/// The name of the area a page is about. A tap changes it.
class AreaButton extends StatelessWidget {
  const AreaButton({
    required this.area,
    required this.onTap,
    this.endsTitle = false,
    super.key,
  });

  /// Null means all of Nepal.
  final Area? area;
  final VoidCallback onTap;

  /// Whether it is the second line of a page's title, as in "Places in
  /// Bharatpur".
  final bool endsTitle;

  /// As far as the title above it grows.
  static const maxTitleScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final area = this.area?.name;
    final secondary = AppPanelColors.of(context).secondary;
    final button = Pressable(
      onTap: onTap,
      label: strings.homeArea(area ?? strings.homeAllNepal),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.extraSmall,
          children: [
            Flexible(
              child: endsTitle
                  ? Text(
                      area == null
                          ? strings.listsInNepal
                          : strings.listsInArea(area),
                      style: AppTypography.largeTitle.style(secondary),
                    )
                  : Text(
                      area ?? strings.homeAllNepal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline.style(
                        Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
            ),
            AppIcon(
              AppIcons.chevronDown,
              size: endsTitle ? 20 : 16,
              color: secondary,
            ),
          ],
        ),
      ),
    );
    if (!endsTitle) return button;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTitleScale,
      child: button,
    );
  }
}
