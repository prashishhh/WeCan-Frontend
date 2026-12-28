import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';

/// Save on one side, the menu and close on the other.
class ItemToolbar extends StatelessWidget {
  const ItemToolbar({
    required this.type,
    required this.onClose,
    this.isSaved,
    this.onSave,
    this.onMore,
    super.key,
  });

  final ItemType type;

  /// Null leaves the bookmark out.
  final bool? isSaved;
  final VoidCallback? onSave;

  /// Report and, for a person, Block. Null leaves the button out, as on the
  /// person's own things.
  final VoidCallback? onMore;
  final VoidCallback onClose;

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
          if (isSaved != null && onSave != null)
            RoundIconButton(
              icon: isSaved ? AppIcons.bookmarkFilled : AppIcons.bookmark,
              label: isSaved ? strings.itemUnsave : strings.itemSave,
              onPhoto: true,
              onTap: onSave,
            ),
          const Spacer(),
          if (onMore != null)
            RoundIconButton(
              icon: AppIcons.more,
              label: type == ItemType.person
                  ? strings.itemMore
                  : strings.itemReportLabel,
              onPhoto: true,
              onTap: onMore,
            ),
          RoundIconButton(
            icon: AppIcons.close,
            label: strings.close,
            onPhoto: true,
            onTap: onClose,
          ),
        ],
      ),
    );
  }
}
