import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Which people of which activity to load.
typedef MembersQuery = ({String activityId, MemberStatus status});

/// Supplies who is in an activity, who asked, or who was invited.
final planMembersProvider = AsyncNotifierProvider.autoDispose
    .family<PlanMembersController, PagedItems<PlanMember>, MembersQuery>(
      PlanMembersController.new,
      retry: (_, _) => null,
    );

class PlanMembersController extends PagedController<PlanMember> {
  PlanMembersController(this.query);

  final MembersQuery query;

  @override
  Future<ListPage<PlanMember>> load(String? cursor) => ref
      .read(planHostProvider)
      .members(query.activityId, query.status, cursor: cursor);

  @override
  PhotoLinks? photoOf(PlanMember item) => item.person.photo;

  @override
  String idOf(PlanMember item) => item.person.userId;
}

/// Supplies whom the person can invite: everybody they are connected with.
final connectionsProvider =
    AsyncNotifierProvider.autoDispose<
      ConnectionsController,
      PagedItems<PlanPerson>
    >(ConnectionsController.new, retry: (_, _) => null);

class ConnectionsController extends PagedController<PlanPerson> {
  @override
  Future<ListPage<PlanPerson>> load(String? cursor) =>
      ref.read(planHostProvider).connections(cursor: cursor);

  @override
  PhotoLinks? photoOf(PlanPerson item) => item.photo;

  @override
  String idOf(PlanPerson item) => item.userId;
}

/// Supplies how everybody stands with the person's own activity, so that
/// nobody is invited twice.
final planStandingsProvider = AsyncNotifierProvider.autoDispose
    .family<PlanStandingsController, Map<String, MemberStatus>, String>(
      PlanStandingsController.new,
      retry: (_, _) => null,
    );

class PlanStandingsController extends AsyncNotifier<Map<String, MemberStatus>> {
  PlanStandingsController(this.activityId);

  final String activityId;

  /// An activity takes 50 people. Beyond these pages the backend's answer
  /// to an invitation tells how somebody stands.
  static const _pages = 5;

  @override
  Future<Map<String, MemberStatus>> build() async {
    final lists = await Future.wait([
      for (final status in MemberStatus.values) _all(status),
    ]);
    return {
      for (final member in lists.expand((list) => list))
        member.person.userId: member.status,
    };
  }

  Future<List<PlanMember>> _all(MemberStatus status) async {
    final host = ref.read(planHostProvider);
    final members = <PlanMember>[];
    String? cursor;
    for (var page = 0; page < _pages; page++) {
      final list = await host.members(activityId, status, cursor: cursor);
      members.addAll(list.items);
      cursor = list.nextCursor;
      if (cursor == null) break;
    }
    return members;
  }

  /// Notes that [userId] now has [status].
  void put(String userId, MemberStatus status) =>
      state = AsyncData({...?state.value, userId: status});
}
