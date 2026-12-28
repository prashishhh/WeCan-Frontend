import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';

/// One thing in a whole list. What has a photo shows it large; people and
/// what they host show a face; a place without a photo shows its drawing;
/// and what has no picture at all shows its name large.
class ItemEntry extends StatelessWidget {
  const ItemEntry({
    required this.item,
    required this.text,
    required this.onTap,
    this.standing,
    super.key,
  });

  final DiscoveryItem item;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// How the person stands with it, such as "Member". It takes the place of
  /// the line above the name.
  final String? standing;

  @override
  Widget build(BuildContext context) => switch (item) {
    Person(:final displayName) ||
    Activity(hostName: final displayName) => PictureEntry(
      picture: _Face(photo: item.picture?.small, name: displayName),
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

  Widget _photo(String photo, VoidCallback onFailed) => PhotoEntry(
    photo: photo,
    words: _words(),
    onFailed: onFailed,
    onTap: onTap,
  );

  /// Plans leave out their day, which stands above them in the list.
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
          above: text.time(startsAt),
          name: title,
          below: strings.activityHost(
            hostName,
            strings.activitySeats(seatsLeft),
          ),
        ),
      Event(:final title, :final startsAt) => (
        above: text.time(startsAt),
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

/// A face that fills its box, or the first letter of the name without a
/// photo.
class _Face extends StatelessWidget {
  const _Face({required this.photo, required this.name});

  final String? photo;
  final String name;

  @override
  Widget build(BuildContext context) => PhotoOr(
    source: photo,
    builder: (context, photo, onFailed) => photo != null
        ? Photo(photo, onFailed: onFailed)
        : ColoredBox(
            color: AppPanelColors.of(context).tint,
            child: Center(
              child: Text(
                name.characters.take(1).toString(),
                textScaler: TextScaler.noScaling,
                style: AppTypography.poster.style(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
  );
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
