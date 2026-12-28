import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/category_icons.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/widgets/list_row.dart';

/// One thing in a long list. Plans lead with their day, everything else
/// with its picture.
class ItemRow extends StatelessWidget {
  const ItemRow({
    required this.item,
    required this.text,
    required this.onTap,
    super.key,
  });

  final DiscoveryItem item;
  final DiscoveryText text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    return switch (item) {
      final Person person => ListRow(
        leading: Avatar(photo: person.photo?.small, size: ListRow.picture),
        title: person.displayName,
        detail: person.sharedInterests.isEmpty
            ? person.area.name
            : person.sharedInterests.join(', '),
        onTap: onTap,
      ),
      final Activity activity => ListRow(
        leading: _Day(activity.startsAt, text),
        title: activity.title,
        detail: _lines([
          text.dayAndTime(activity.startsAt),
          strings.activityHost(
            activity.hostName,
            strings.activitySeats(activity.seatsLeft),
          ),
        ]),
        trailing: Avatar(
          photo: activity.hostPhoto?.small,
          size: ListRow.picture,
        ),
        onTap: onTap,
      ),
      final Event event => ListRow(
        leading: _Day(event.startsAt, text),
        title: event.title,
        detail: text.dayAndTime(event.startsAt),
        trailing: switch (event.cover) {
          final cover? => RowPicture(photo: cover.small),
          null => null,
        },
        onTap: onTap,
      ),
      final Community community => ListRow(
        leading: RowPicture(
          photo: community.cover?.small,
          fallback: RowIcon(interestCategoryIcon(community.category)),
        ),
        title: community.name,
        detail: strings.communityMembers(community.members),
        onTap: onTap,
      ),
      final Place place => ListRow(
        leading: RowPicture(
          photo: place.cover?.small,
          fallback: PlacePicture(category: place.category),
        ),
        title: place.name,
        detail: strings.placeLine(
          text.placeCategory(place.category),
          place.address ?? place.area.name,
        ),
        onTap: onTap,
      ),
      final Opportunity opportunity => ListRow(
        leading: RowPicture(
          fallback: RowIcon(opportunityCategoryIcon(opportunity.category)),
        ),
        title: opportunity.title,
        detail: _lines([
          opportunity.category.name,
          if (opportunity.closesAt case final closesAt?)
            strings.opportunityCloses(text.date(closesAt)),
        ]),
        onTap: onTap,
      ),
    };
  }

  static String _lines(List<String> lines) => lines.join('\n');
}

/// The small square at the start or end of a row: a photo, or [fallback]
/// without one and when it does not load.
class RowPicture extends StatelessWidget {
  const RowPicture({
    this.photo,
    this.fallback = const SizedBox.expand(),
    super.key,
  });

  final String? photo;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: ListRow.picture,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: PhotoOr(
        source: photo,
        builder: (context, photo, onFailed) =>
            photo == null ? fallback : Photo(photo, onFailed: onFailed),
      ),
    ),
  );
}

/// Stands in for a picture: the icon of a category on the quiet tint.
class RowIcon extends StatelessWidget {
  const RowIcon(this.icon, {super.key});

  final AppIcons icon;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppPanelColors.of(context).tint,
    child: Center(
      child: AppIcon(
        icon,
        size: 24,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

/// "Sun" over "27". The words beside it say the same day in full.
class _Day extends StatelessWidget {
  const _Day(this.moment, this.text);

  final DateTime moment;
  final DiscoveryText text;

  /// The day stops growing here, so the title keeps its room.
  static const _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _maxTextScale,
    child: SizedBox(
      width: ListRow.picture,
      child: Column(
        children: [
          Text(
            text.shortWeekday(moment),
            maxLines: 1,
            style: AppTypography.footnote.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
          Text(
            text.dayNumber(moment),
            maxLines: 1,
            style: AppTypography.title2.style(
              Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    ),
  );
}
