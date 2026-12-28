import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Says that nothing fits, and offers to look further away.
class SearchNothing extends StatelessWidget {
  const SearchNothing({
    required this.text,
    required this.onLookEverywhere,
    super.key,
  });

  final String text;

  /// Null when all of Nepal was searched already.
  final VoidCallback? onLookEverywhere;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final onLookEverywhere = this.onLookEverywhere;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              strings.searchNothing(text),
              style: AppTypography.title2
                  .withWeight(FontWeight.w700)
                  .style(Theme.of(context).colorScheme.onSurface),
            ),
          ),
          const SizedBox(height: AppSpacing.extraSmall),
          Text(
            onLookEverywhere == null
                ? strings.searchNothingAnywhere
                : strings.searchNothingBody,
            style: AppTypography.body.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
          if (onLookEverywhere != null) ...[
            const SizedBox(height: AppSpacing.large),
            WeCanButton(
              label: strings.searchEverywhere,
              onPressed: onLookEverywhere,
            ),
          ],
        ],
      ),
    );
  }
}
