import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';
import 'package:we_can/features/discovery/domain/saved_repository.dart';

/// What was saved in the demo, from the same state as the bookmarks on the
/// pages. One item is gone, so that case can be seen too.
final class DemoSavedRepository implements SavedRepository {
  DemoSavedRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  @override
  Future<ListPage<SavedItem>> saved({ItemType? type, String? cursor}) async {
    await Future<void>.delayed(_discovery.delay);
    return ListPage([
      for (final ref in _discovery.participation.saved.toList().reversed)
        if (type == null || ref.type == type) _saved(ref),
    ]);
  }

  SavedItem _saved(ItemRef ref) {
    final item = _discovery.find(ref);
    if (item == null) return SavedItem.gone(ref);
    final (String title, DateTime? startsAt, Choice? category) = switch (item) {
      Person(:final displayName) => (displayName, null, null),
      Activity(:final title, :final startsAt) ||
      Event(:final title, :final startsAt) => (title, startsAt, null),
      Community(:final name, :final category) ||
      Place(:final name, :final category) => (name, null, category),
      Opportunity(:final title, :final category) => (title, null, category),
    };
    return SavedItem(
      ref: ref,
      title: title,
      startsAt: startsAt,
      category: category,
      areaName: item is Place
          ? item.area.name
          : DemoDiscoveryRepository.homeArea.name,
      picture: item.picture,
    );
  }
}
