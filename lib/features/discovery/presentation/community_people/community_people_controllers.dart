import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Supplies how people stand with a community, so that nobody is invited
/// twice.
final communityStandingsProvider = AsyncNotifierProvider.autoDispose
    .family<CommunityStandings, Map<String, CommunityPeopleList>, String>(
      CommunityStandings.new,
      retry: (_, _) => null,
    );

class CommunityStandings
    extends AsyncNotifier<Map<String, CommunityPeopleList>> {
  CommunityStandings(this.communityId);

  final String communityId;

  /// A large community has more members than this reads. Beyond these pages
  /// the backend's answer to an invitation tells how somebody stands.
  static const _pages = 5;

  @override
  Future<Map<String, CommunityPeopleList>> build() async {
    const lists = [
      CommunityPeopleList.pending,
      CommunityPeopleList.accepted,
      CommunityPeopleList.invited,
    ];
    final people = await Future.wait([for (final list in lists) _all(list)]);
    return {
      for (final (index, ids) in people.indexed)
        for (final id in ids) id: lists[index],
    };
  }

  Future<List<String>> _all(CommunityPeopleList list) async {
    final people = ref.read(communityPeopleProvider);
    final ids = <String>[];
    String? cursor;
    for (var page = 0; page < _pages; page++) {
      final members = await people.members(communityId, list, cursor: cursor);
      ids.addAll(members.items.map((member) => member.person.userId));
      cursor = members.nextCursor;
      if (cursor == null) break;
    }
    return ids;
  }

  /// Notes that [userId] now is in [list].
  void put(String userId, CommunityPeopleList list) =>
      state = AsyncData({...?state.value, userId: list});
}
