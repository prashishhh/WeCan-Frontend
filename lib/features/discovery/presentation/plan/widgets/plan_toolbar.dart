import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// The way out of a plan on the left; the bookmark and the menu on the
/// right.
class PlanToolbar extends StatelessWidget {
  const PlanToolbar({
    required this.onClose,
    this.isStep = false,
    this.isSaved,
    this.onSave,
    this.onMore,
    this.moreLabel,
    super.key,
  });

  /// The room it takes below the clock of the phone.
  static const height = AppSpacing.minTapTarget + AppSpacing.extraSmall * 2;

  final VoidCallback onClose;

  /// Whether it leads back to the step before, instead of closing.
  final bool isStep;

  /// Null leaves the bookmark out.
  final bool? isSaved;
  final VoidCallback? onSave;

  /// Null leaves the menu out.
  final VoidCallback? onMore;
  final String? moreLabel;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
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
            icon: isStep ? AppIcons.back : AppIcons.close,
            label: isStep ? strings.backLabel : strings.close,
            onPhoto: true,
            onTap: onClose,
          ),
          const Spacer(),
          if (isSaved != null && onSave != null)
            RoundIconButton(
              icon: isSaved ? AppIcons.bookmarkFilled : AppIcons.bookmark,
              label: isSaved ? strings.itemUnsave : strings.itemSave,
              onPhoto: true,
              onTap: onSave,
            ),
          if (onMore != null)
            RoundIconButton(
              icon: AppIcons.more,
              label: moreLabel ?? strings.itemReportLabel,
              onPhoto: true,
              onTap: onMore,
            ),
        ],
      ),
    );
  }
}
