import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Looks after a plan that was published: who is in, who is invited, what
/// the organizer writes, and the cover.
///
/// Failures are thrown as `AppException` with the backend's code.
abstract interface class PlanHost {
  /// The people of an activity, soonest first. Only its host sees who
  /// waits and who is invited; members see who is in.
  Future<ListPage<PlanMember>> members(
    String activityId,
    MemberStatus status, {
    String? cursor,
  });

  /// Gives a seat to somebody who asked for one.
  Future<void> accept(String activityId, String userId);

  /// Turns down a request. They cannot ask again, unless they are invited.
  Future<void> decline(String activityId, String userId);

  /// Takes the seat and the group chat away, or takes back an invitation.
  Future<void> remove(String activityId, String userId);

  /// Invites somebody the person is connected with.
  Future<void> invite(String activityId, String userId);

  /// Whom the person can invite.
  Future<ListPage<PlanPerson>> connections({String? cursor});

  Future<ListPage<EventGuest>> guests(String eventId, {String? cursor});

  /// Takes the seat away. They cannot register again.
  Future<void> removeGuest(String eventId, String userId);

  /// What the organizer wrote, newest first. Only the organizer and
  /// registered people read it.
  Future<ListPage<EventUpdate>> updates(String eventId, {String? cursor});

  /// Sends [text] to everybody who registered. [clientUpdateId] is a random
  /// UUID made once for the update and repeated with every attempt, so that
  /// nobody is told twice.
  Future<void> sendUpdate(
    String eventId, {
    required String clientUpdateId,
    required String text,
  });

  /// Sends the picture at [path] on the phone. The team looks at it before
  /// others see it. It replaces one that waits or was refused.
  Future<void> setCover(String eventId, {required String path});

  Future<void> removeCover(String eventId);
}
