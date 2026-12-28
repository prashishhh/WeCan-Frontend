import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/search_repository.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';

/// Searches the names and categories of the demo's things.
final class DemoSearchRepository implements SearchRepository {
  DemoSearchRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  /// As many as the backend sends of each kind.
  static const _most = 6;

  @override
  Future<SearchResults> search(String text, {Area? area}) async {
    await Future<void>.delayed(_discovery.delay);
    List<T> found<T extends DiscoveryItem>(ItemType type) => _discovery
        .all(type, area: area)
        .whereType<T>()
        .where((item) => demoSearchFinds(item, text))
        .take(_most)
        .toList();
    return SearchResults(
      activities: found(ItemType.activity),
      events: found(ItemType.event),
      communities: found(ItemType.community),
      places: found(ItemType.place),
      opportunities: found(ItemType.opportunity),
    );
  }
}

/// Whether every word of [text] starts a word of [item], as on the backend.
/// Capitals and accents do not matter.
bool demoSearchFinds(DiscoveryItem item, String text) {
  final words = _words(switch (item) {
    Person() => '',
    Activity(:final title) || Event(:final title) => title,
    Community(:final name, :final category) => '$name ${category.name}',
    Place(:final name, :final category, :final address, :final area) =>
      '$name ${category.name} ${address ?? ''} ${area.name} ${area.district}',
    Opportunity(:final title, :final category) => '$title ${category.name}',
  });
  return _words(text)
      .every((typed) => words.any((word) => word.startsWith(typed)));
}

Iterable<String> _words(String text) => text
    .toLowerCase()
    .replaceAll('é', 'e')
    .split(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true))
    .where((word) => word.isNotEmpty);
