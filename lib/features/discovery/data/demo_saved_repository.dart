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

  /// The cards of plans do not show a category, so it is named here.
  static const _planCategories = {
    'badminton': Choice(code: 'sports', name: 'Sports'),
    'football': Choice(code: 'sports', name: 'Sports'),
    'spice': Choice(code: 'food', name: 'Food'),
    'sketching': Choice(code: 'arts', name: 'Arts and culture'),
    'hike': Choice(code: 'hiking', name: 'Hiking and trekking'),
    'ride': Choice(code: 'cycling', name: 'Cycling'),
    'craft': Choice(code: 'arts', name: 'Arts and culture'),
  };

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
      Event(
        :final title,
        :final startsAt,
      ) => (title, startsAt, _planCategories[ref.id]),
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
      cover: item is Activity ? null : item.picture,
      host: item is Activity
          ? (userId: item.id, name: item.hostName, photo: item.hostPhoto)
          : null,
    );
  }
}
