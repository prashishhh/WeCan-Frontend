import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';

/// One saved thing, in the look of the whole lists: its picture if it has
/// one, and when it is or what it is.
class SavedEntry extends StatelessWidget {
  const SavedEntry({
    required this.item,
    required this.text,
    required this.onTap,
    super.key,
  });

  final SavedItem item;
  final DiscoveryText text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = item.category;
    final startsAt = item.startsAt;
    final isPlace = item.ref.type == ItemType.place;
    final words = (
      above: startsAt != null
          ? text.dayAndTime(startsAt)
          : category == null
          ? text.strings.savedType(item.ref.type.name)
          : isPlace
          ? text.placeCategory(category)
          : category.name,
      name: item.title ?? '',
      below: item.areaName,
    );
    return PhotoOr(
      source: item.picture?.small,
      builder: (context, photo, onFailed) {
        final picture = photo != null
            ? Photo(photo, onFailed: onFailed)
            : isPlace && category != null
            ? PlacePicture(category: category)
            : null;
        return picture == null
            ? TitleEntry(words: words, onTap: onTap)
            : PictureEntry(picture: picture, words: words, onTap: onTap);
      },
    );
  }
}

/// Something that was saved and is gone. No reason is known.
class GoneEntry extends StatelessWidget {
  const GoneEntry({required this.onRemove, super.key});

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Row(
      spacing: AppSpacing.small,
      children: [
        Expanded(
          child: Text(
            strings.savedGone,
            style: AppTypography.title3.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
        ),
        WeCanButton(
          label: strings.savedRemove,
          kind: WeCanButtonKind.text,
          onPressed: onRemove,
        ),
      ],
    );
  }
}
