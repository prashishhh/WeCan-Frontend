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
  const AreaButton({required this.area, required this.onTap, super.key});

  /// Null means all of Nepal.
  final Area? area;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = area?.name ?? strings.homeAllNepal;
    return Pressable(
      onTap: onTap,
      label: strings.homeArea(name),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.extraSmall,
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.style(
                  Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            AppIcon(
              AppIcons.chevronDown,
              size: 16,
              color: AppPanelColors.of(context).secondary,
            ),
          ],
        ),
      ),
    );
  }
}
