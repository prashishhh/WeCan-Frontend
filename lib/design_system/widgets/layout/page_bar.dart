import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// The top of a page whose content is large already: the way back, a small
/// title, and at most one button. It has no line and no fill of its own.
class PageBar extends StatelessWidget {
  const PageBar({
    required this.title,
    required this.onBack,
    this.action,
    this.onPanel = false,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? action;

  /// Whether it stands on the navy panel.
  final bool onPanel;

  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.extraSmall,
        AppSpacing.screenEdge,
        AppSpacing.extraSmall,
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTitleScale,
        child: Row(
          spacing: AppSpacing.small,
          children: [
            RoundIconButton(
              icon: AppIcons.back,
              label: AppLocalizations.of(context).backLabel,
              onPhoto: onPanel,
              onTap: onBack,
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.headline.style(
                    onPanel
                        ? AppPanelColors.of(context).onFeature
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            // Keeps the title in the middle when there is no button.
            action ?? const SizedBox(width: AppSpacing.minTapTarget),
          ],
        ),
      ),
    );
  }
}
