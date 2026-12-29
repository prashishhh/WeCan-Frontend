import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// The way back on the left, the bookmark and the menu on the right, and a
/// small [title] between them for a preview.
class LetterToolbar extends StatelessWidget {
  const LetterToolbar({
    required this.onBack,
    this.title,
    this.isSaved,
    this.onSave,
    this.onMore,
    super.key,
  });

  final VoidCallback onBack;
  final String? title;

  /// Null leaves the bookmark out.
  final bool? isSaved;
  final VoidCallback? onSave;

  /// Null leaves the menu out.
  final VoidCallback? onMore;

  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final title = this.title;
    final isSaved = this.isSaved;
    final onSave = this.onSave;
    final onMore = this.onMore;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.extraSmall,
      ),
      child: Row(
        spacing: AppSpacing.extraSmall,
        children: [
          RoundIconButton(
            icon: AppIcons.back,
            label: strings.backLabel,
            onTap: onBack,
          ),
          Expanded(
            child: title == null
                ? const SizedBox.shrink()
                : MediaQuery.withClampedTextScaling(
                    maxScaleFactor: _maxTitleScale,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.subheadline
                          .withWeight(FontWeight.w600)
                          .style(Theme.of(context).colorScheme.onSurface),
                    ),
                  ),
          ),
          if (isSaved != null && onSave != null)
            RoundIconButton(
              icon: isSaved ? AppIcons.bookmarkFilled : AppIcons.bookmark,
              label: isSaved ? strings.itemUnsave : strings.itemSave,
              onTap: onSave,
            ),
          if (onMore != null)
            RoundIconButton(
              icon: AppIcons.more,
              label: strings.opportunityMenu,
              onTap: onMore,
            ),
          // Keeps a title in the middle.
          if (title != null) const SizedBox(width: AppSpacing.minTapTarget),
        ],
      ),
    );
  }
}
