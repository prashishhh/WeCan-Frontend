import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/area.dart';

/// How large the name of the area stands on a page.
enum AreaButtonSize {
  /// The name alone, small, as on the home page.
  plain,

  /// "in Bharatpur" on a line of its own, as on the search page.
  line,

  /// "In Bharatpur" as the title of a part of a page.
  heading,

  /// The second line of a page's title, as in "Places in Bharatpur".
  title,
}

/// The name of the area a page is about. A tap changes it.
class AreaButton extends StatelessWidget {
  const AreaButton({
    required this.area,
    required this.onTap,
    this.size = AreaButtonSize.plain,
    super.key,
  });

  /// Null means all of Nepal.
  final Area? area;
  final VoidCallback onTap;

  final AreaButtonSize size;

  /// As far as the title above it grows.
  static const maxTitleScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final area = this.area?.name;
    final isHeading = size == AreaButtonSize.heading;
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
              child: size != AreaButtonSize.plain
                  ? Text(
                      switch ((isHeading, area)) {
                        (true, null) => strings.communitiesInNepal,
                        (true, final area?) => strings.communitiesIn(area),
                        (false, null) => strings.listsInNepal,
                        (false, final area?) => strings.listsInArea(area),
                      },
                      style:
                          (size == AreaButtonSize.title
                                  ? AppTypography.largeTitle
                                  : AppTypography.title2.withWeight(
                                      FontWeight.w700,
                                    ))
                              .style(
                                isHeading
                                    ? Theme.of(context).colorScheme.onSurface
                                    : secondary,
                              ),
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
              size: size == AreaButtonSize.plain ? 16 : 20,
              color: secondary,
            ),
          ],
        ),
      ),
    );
    if (size == AreaButtonSize.plain) return button;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTitleScale,
      child: button,
    );
  }
}
