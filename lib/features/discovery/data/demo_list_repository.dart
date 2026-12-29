import 'package:we_can/features/discovery/data/demo_community.dart';
import 'package:we_can/features/discovery/data/demo_community_samples.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_search_repository.dart';
import 'package:we_can/features/discovery/data/plan_days_range.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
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
  Future<List<DiscoveryItem>> plansOf(String communityId) async {
    await Future<void>.delayed(_discovery.delay);
    final samples = demoCommunityPlans[communityId] ?? const <String>{};
    bool belongs(DiscoveryItem item) {
      final made = _discovery.participation.made[item.id];
      if (made == null) return samples.contains(item.id);
      return made.form.community?.id == communityId &&
          made.status == PlanStatus.published;
    }

    final items = <String, DiscoveryItem>{
      for (final item in [
        ..._discovery.all(ItemType.activity),
        ..._discovery.all(ItemType.event),
        ...DemoOwnPlans(_discovery).hidden,
      ])
        if (belongs(item)) item.id: item,
    };
    return items.values.toList()
      ..sort((a, b) => _startOf(a).compareTo(_startOf(b)));
  }

  static DateTime _startOf(DiscoveryItem item) => switch (item) {
    Activity(:final startsAt) || Event(:final startsAt) => startsAt,
    _ => DateTime(0),
  };

  @override
  Future<List<OwnEntry>> own(ItemType type) async {
    await Future<void>.delayed(_discovery.delay);
    return switch (type) {
      ItemType.community => [
        for (final one in _discovery.communities.values)
          if (_standingIn(one) case final standing?)
            OwnEntry(
              ref: ItemRef(ItemType.community, one.id),
              title: one.form.name,
              standing: standing,
              waiting: standing == OwnStanding.runs
                  ? one.people.values
                        .where((p) => p.list == CommunityPeopleList.pending)
                        .length
                  : 0,
              cover: one.cover,
              newPosts: one.newPosts,
            ),
      ],
      ItemType.opportunity => [
        for (final ref in _discovery.participation.asked)
          if (ref.type == type)
            if (_discovery.find(ref) case Opportunity(:final title))
              OwnEntry(ref: ref, title: title, standing: OwnStanding.applied),
      ],
      _ => const [],
    };
  }

  static OwnStanding? _standingIn(DemoCommunity community) {
    final me = community.people[DemoGroups.own];
    return switch (me?.list) {
      CommunityPeopleList.pending => OwnStanding.asked,
      CommunityPeopleList.invited => OwnStanding.invited,
      CommunityPeopleList.banned || null => null,
      CommunityPeopleList.accepted => switch (community.status) {
        CommunityStatus.draft => OwnStanding.draft,
        CommunityStatus.waitingForCheck => OwnStanding.checked,
        CommunityStatus.closed when me!.role == CommunityRole.owner => null,
        _ when me!.role.canManage => OwnStanding.runs,
        _ => OwnStanding.member,
      },
    };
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
}
