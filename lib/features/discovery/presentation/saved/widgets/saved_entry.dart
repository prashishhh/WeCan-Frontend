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
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// One saved thing, in the look of the whole lists: its picture if it has
/// one, or the face of the host for an activity.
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
    final kind = category == null
        ? text.strings.savedType(item.ref.type.name)
        : item.ref.type == ItemType.place
        ? text.placeCategory(category)
        : category.name;
    final startsAt = item.startsAt;
    final host = item.host;
    final words = (
      above: startsAt == null ? kind : text.dayAndTime(startsAt),
      name: item.title ?? '',
      // A plan says when it is first, so what it is moves down.
      below: [
        if (startsAt != null) kind,
        ?host?.name,
        ?item.areaName,
      ].join(' · '),
    );
    if (host != null) {
      return PictureEntry(
        picture: FacePicture(photo: host.photo?.small, name: host.name),
        words: words,
        onTap: onTap,
      );
    }
    return PhotoOr(
      source: item.cover?.small,
      builder: (context, photo, onFailed) {
        final picture = photo != null
            ? Photo(photo, onFailed: onFailed)
            : item.ref.type == ItemType.place && category != null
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
