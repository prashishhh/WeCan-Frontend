import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// One thing in a whole list. What has a photo shows it large; people and
/// what they host show a face; a place without a photo shows its drawing;
/// and what has no picture at all shows its words alone.
class ItemEntry extends StatelessWidget {
  const ItemEntry({
    required this.item,
    required this.text,
    required this.onTap,
    this.standing,
    this.isCompact = false,
    super.key,
  });

  final DiscoveryItem item;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// How the person stands with it, such as "Member". It takes the place of
  /// the line above the name.
  final String? standing;

  /// Shows a photo small, beside the words, and says the day of a plan. For
  /// pages that mix kinds and have no title above each day.
  final bool isCompact;

  @override
  Widget build(BuildContext context) => switch (item) {
    Person(:final displayName) ||
    Activity(hostName: final displayName) => PictureEntry(
      picture: FacePicture(photo: item.picture?.small, name: displayName),
      words: _words(),
      onTap: onTap,
    ),
    Place(:final category) => PhotoOr(
      source: item.picture?.small,
      builder: (context, photo, onFailed) => photo != null
          ? _photo(photo, onFailed)
          : PictureEntry(
              picture: PlacePicture(category: category),
              words: _words(),
              onTap: onTap,
            ),
    ),
    Event() || Community() || Opportunity() => PhotoOr(
      source: item.picture?.small,
      builder: (context, photo, onFailed) => photo != null
          ? _photo(photo, onFailed)
          : TitleEntry(words: _words(), onTap: onTap),
    ),
  };

  Widget _photo(String photo, VoidCallback onFailed) => isCompact
      ? PictureEntry(
          picture: Photo(photo, onFailed: onFailed),
          words: _words(),
          onTap: onTap,
        )
      : PhotoEntry(
          photo: photo,
          words: _words(),
          onFailed: onFailed,
          onTap: onTap,
        );

  String _moment(DateTime startsAt) =>
      isCompact ? text.dayAndTime(startsAt) : text.time(startsAt);

  /// Plans leave out their day when it stands above them in the list.
  EntryWords _words() {
    final strings = text.strings;
    final (:above, :name, :below) = switch (item) {
      Person(:final displayName, :final area, :final sharedInterests) => (
        above: null,
        name: displayName,
        below: sharedInterests.isEmpty ? area.name : sharedInterests.join(', '),
      ),
      Activity(
        :final title,
        :final startsAt,
        :final hostName,
        :final seatsLeft,
      ) =>
        (
          above: _moment(startsAt),
          name: title,
          below: strings.activityHost(
            hostName,
            strings.activitySeats(seatsLeft),
          ),
        ),
      Event(:final title, :final startsAt) => (
        above: _moment(startsAt),
        name: title,
        below: null,
      ),
      Community(:final name, :final category, :final members) => (
        above: category.name,
        name: name,
        below: strings.communityMembers(members),
      ),
      Place(:final name, :final category, :final address, :final area) => (
        above: text.placeCategory(category),
        name: name,
        below: address ?? area.name,
      ),
      Opportunity(
        :final title,
        :final category,
        :final publisherName,
        :final closesAt,
      ) =>
        (
          above: category.name,
          name: title,
          below: [
            strings.opportunityFrom(publisherName),
            if (closesAt != null)
              strings.opportunityCloses(text.date(closesAt)),
          ].join(' · '),
        ),
    };
    return (above: standing ?? above, name: name, below: below);
  }
}

/// "Today 27 December", above the first plan of each day.
class DayTitle extends StatelessWidget {
  const DayTitle({required this.moment, required this.text, super.key});

  final DateTime moment;
  final DiscoveryText text;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.title2.withWeight(FontWeight.w700);
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: text.dayName(moment),
              style: style.style(Theme.of(context).colorScheme.onSurface),
            ),
            const WidgetSpan(child: SizedBox(width: AppSpacing.small)),
            TextSpan(
              text: text.date(moment),
              style: AppTypography.title2
                  .withWeight(FontWeight.w500)
                  .style(AppPanelColors.of(context).secondary),
            ),
          ],
        ),
      ),
    );
  }
}
