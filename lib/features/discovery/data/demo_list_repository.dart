import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';

/// Hands out the things of [DemoDiscoveryRepository] page by page, as the
/// server would. There are enough places in Bharatpur for a second page.
final class DemoListRepository implements ListRepository {
  DemoListRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  @override
  Future<ListPage<DiscoveryItem>> browse(
    ItemType type, {
    Area? area,
    String? cursor,
  }) async {
    await Future<void>.delayed(_discovery.delay);
    final items = _discovery.all(type, area: area);
    final start = int.tryParse(cursor ?? '') ?? 0;
    final end = start + ListPage.size;
    return ListPage(
      items.skip(start).take(ListPage.size).toList(),
      nextCursor: end < items.length ? '$end' : null,
    );
  }

  @override
  Future<List<OwnEntry>> own(ItemType type) async {
    await Future<void>.delayed(_discovery.delay);
    final participation = _discovery.participation;
    final (refs, standing) = switch (type) {
      ItemType.community => (participation.joined, OwnStanding.member),
      ItemType.opportunity => (participation.asked, OwnStanding.applied),
      _ => (const <ItemRef>{}, OwnStanding.member),
    };
    return [
      for (final ref in refs)
        if (ref.type == type)
          if (_discovery.find(ref) case final item?)
            OwnEntry(ref: ref, title: _title(item), standing: standing),
    ];
  }

  static String _title(DiscoveryItem item) => switch (item) {
    Community(:final name) => name,
    Opportunity(:final title) => title,
    _ => '',
  };
}
