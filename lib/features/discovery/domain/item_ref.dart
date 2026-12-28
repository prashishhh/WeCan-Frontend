import 'package:we_can/features/discovery/domain/discovery_item.dart';

/// The kinds of thing that have a page of their own.
enum ItemType { person, activity, event, community, place, opportunity }

/// Names one thing, so a page can load it by itself.
final class ItemRef {
  const ItemRef(this.type, this.id);

  factory ItemRef.of(DiscoveryItem item) => ItemRef(switch (item) {
    Person() => ItemType.person,
    Activity() => ItemType.activity,
    Event() => ItemType.event,
    Community() => ItemType.community,
    Place() => ItemType.place,
    Opportunity() => ItemType.opportunity,
  }, item.id);

  final ItemType type;
  final String id;

  /// People cannot be saved: following someone who never agreed to a
  /// contact would work around the rules on requests.
  bool get canBeSaved => type != ItemType.person;

  @override
  bool operator ==(Object other) =>
      other is ItemRef && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);
}
