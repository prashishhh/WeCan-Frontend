import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Which people of a community. The names are the backend's codes.
enum CommunityPeopleList {
  /// They asked to join and wait for an answer.
  pending,
  accepted,
  invited,
  banned,
}

/// Somebody in a community, or on the way into or out of it.
final class CommunityMember {
  const CommunityMember({
    required this.person,
    required this.role,
    required this.since,
  });

  final PlanPerson person;
  final CommunityRole role;

  /// When they asked, were invited, got in or were banned.
  final DateTime since;

  CommunityMember withRole(CommunityRole role) =>
      CommunityMember(person: person, role: role, since: since);
}

/// The people of a community and what its owner and admins do for them.
///
/// Failures are thrown as `AppException` with the backend's code. Somebody
/// who is declined, removed or banned is not told.
abstract interface class CommunityPeople {
  /// Members see who is in; the other lists are for the owner and admins.
  Future<ListPage<CommunityMember>> members(
    String communityId,
    CommunityPeopleList list, {
    String? cursor,
  });

  Future<void> accept(String communityId, String userId);

  /// They can ask again after 30 days.
  Future<void> decline(String communityId, String userId);

  /// Takes somebody out, or takes back an invitation. With [ban] they do
  /// not find the community any more, until somebody invites them.
  Future<void> remove(String communityId, String userId, {bool ban = false});

  /// Only the owner changes roles, and not to [CommunityRole.owner].
  Future<void> changeRole(
    String communityId,
    String userId,
    CommunityRole role,
  );

  /// Invites somebody the person is connected with. It also lifts a ban.
  Future<void> invite(String communityId, String userId);

  /// Makes a member the owner. The person stays as an admin and cannot undo
  /// this.
  Future<void> handOver(String communityId, String userId);
}
