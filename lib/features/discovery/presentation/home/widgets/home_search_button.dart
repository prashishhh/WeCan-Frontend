import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// Looks like a search field and opens the search page, where typing
/// happens. People cannot be searched for, so the hint leaves them out.
class HomeSearchButton extends StatelessWidget {
  const HomeSearchButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      label: strings.homeSearchLabel,
      radius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.small,
        ),
        decoration: ShapeDecoration(
          color: colors.card,
          shape: const StadiumBorder(),
        ),
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            AppIcon(AppIcons.search, size: 20, color: colors.secondary),
            Expanded(
              child: Text(
                strings.homeSearch,
                style: AppTypography.callout.style(colors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
