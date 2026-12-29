import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/category_icons.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// The picture its page shows for [item]: its own, or the face of whoever
/// published an opportunity.
PhotoLinks? photoOf(DiscoveryItem item) => switch (item) {
  Person(:final photo) => photo,
  Event(:final cover) ||
  Community(:final cover) ||
  Place(:final cover) => cover,
  Opportunity(:final publisher) => publisher.photo,
  Activity() => null,
};

/// The name of [item], as its page and the sheets over it say it.
String titleOf(DiscoveryItem item) => switch (item) {
  Person(:final displayName) => displayName,
  Activity(:final title) ||
  Event(:final title) ||
  Opportunity(:final title) => title,
  Community(:final name) || Place(:final name) => name,
};

/// The line under the name.
String subtitleOf(DiscoveryItem item, DiscoveryText text) => switch (item) {
  Person(:final sharedInterests) => sharedInterests.join(', '),
  Activity(:final startsAt) ||
  Event(:final startsAt) => text.dayAndTime(startsAt),
  Community(:final members) => text.strings.communityMembers(members),
  Place() => text.strings.placeLine(
    text.placeCategory(item.category),
    item.address ?? item.area.name,
  ),
  Opportunity(:final category) => category.name,
};

/// What stands above the name of something without a picture: the day of a
/// plan, or an icon.
class ItemMark extends StatelessWidget {
  const ItemMark({required this.item, required this.text, super.key});

  final DiscoveryItem item;
  final DiscoveryText text;

  static const _icon = 72.0;

  @override
  Widget build(BuildContext context) {
    final color = AppPanelColors.of(context).onFeature;
    return switch (item) {
      Activity(:final startsAt) || Event(:final startsAt) => ExcludeSemantics(
        // The line under the name says the day too.
        child: Column(
          children: [
            Text(
              text.shortWeekday(startsAt),
              style: AppTypography.callout
                  .withWeight(FontWeight.w600)
                  .style(color),
            ),
            Text(
              text.dayNumber(startsAt),
              style: AppTypography.day.style(color),
            ),
          ],
        ),
      ),
      Community(:final category) => AppIcon(
        interestCategoryIcon(category),
        size: _icon,
        color: color,
      ),
      Person() => AppIcon(AppIcons.person, size: _icon, color: color),
      // A place has a drawing instead, and an opportunity only words.
      Place() || Opportunity() => const SizedBox.shrink(),
    };
  }
}
