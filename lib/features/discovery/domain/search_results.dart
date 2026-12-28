import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';

/// What a search found, with up to six cards of each kind.
///
/// A list is null while its feature is switched off. People are never
/// among them: nobody can be looked up by name.
final class SearchResults {
  const SearchResults({
    this.activities,
    this.events,
    this.communities,
    this.places,
    this.opportunities,
  });

  final List<Activity>? activities;
  final List<Event>? events;
  final List<Community>? communities;
  final List<Place>? places;
  final List<Opportunity>? opportunities;

  List<DiscoveryItem> of(ItemType type) =>
      switch (type) {
        ItemType.person => null,
        ItemType.activity => activities,
        ItemType.event => events,
        ItemType.community => communities,
        ItemType.place => places,
        ItemType.opportunity => opportunities,
      } ??
      const [];

  bool get isEmpty => ItemType.values.every((type) => of(type).isEmpty);
}
