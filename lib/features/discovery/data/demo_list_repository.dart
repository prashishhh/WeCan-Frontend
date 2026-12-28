import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_search_repository.dart';
import 'package:we_can/features/discovery/data/plan_days_range.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';

/// Hands out the things of [DemoDiscoveryRepository] page by page, as the
/// server would. There are enough places in Bharatpur for a second page.
final class DemoListRepository implements ListRepository {
  DemoListRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  @override
  Future<ListPage<DiscoveryItem>> browse(
    ItemType type, {
    Area? area,
    String? category,
    PlanDays days = PlanDays.any,
    String? text,
    String? cursor,
  }) async {
    await Future<void>.delayed(_discovery.delay);
    final range = days.rangeAt(_discovery.clock());
    final items = [
      for (final item in _discovery.all(type, area: area))
        if ((category == null || _category(item) == category) &&
            (range == null || _startsWithin(item, range)) &&
            (text == null || demoSearchFinds(item, text)))
          item,
    ];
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

  @override
  Future<List<Choice>> categories(ItemType type) async => switch (type) {
    ItemType.community => DemoDiscoveryRepository.interests,
    ItemType.place => DemoDiscoveryRepository.placeCategories,
    ItemType.opportunity => DemoDiscoveryRepository.opportunityCategories,
    ItemType.person || ItemType.activity || ItemType.event => const [],
  };

  static String? _category(DiscoveryItem item) => switch (item) {
    Community(:final category) ||
    Place(:final category) ||
    Opportunity(:final category) => category.code,
    Person() || Activity() || Event() => null,
  };

  static bool _startsWithin(DiscoveryItem item, (DateTime, DateTime) range) =>
      switch (item) {
        Activity(:final startsAt) || Event(:final startsAt) =>
          !startsAt.isBefore(range.$1) && startsAt.isBefore(range.$2),
        _ => true,
      };

  static String _title(DiscoveryItem item) => switch (item) {
    Community(:final name) => name,
    Opportunity(:final title) => title,
    _ => '',
  };
}
