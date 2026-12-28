import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';

/// What the person did in the demo. The home page and the pages of single
/// things share it, so joining on one shows on the other. It is forgotten
/// when the app closes.
final class DemoParticipation {
  DemoParticipation({bool isNewcomer = false}) {
    if (isNewcomer) return;
    joined.addAll(const [
      ItemRef(ItemType.event, 'hike'),
      ItemRef(ItemType.community, 'cyclists'),
    ]);
    saved.addAll(const [
      // Nothing has this name: it stands for something that was cancelled.
      ItemRef(ItemType.activity, 'cancelled'),
      ItemRef(ItemType.opportunity, 'reading'),
      ItemRef(ItemType.activity, 'badminton'),
      ItemRef(ItemType.place, 'city-park'),
      ItemRef(ItemType.event, 'hike'),
    ]);
    unread.addAll(const [
      'activityInvited',
      'connectionRequested',
      'communityReplied',
    ]);
  }

  /// Activities, events and communities the person is in.
  final joined = <ItemRef>{};

  /// Requests and applications that wait for an answer.
  final asked = <ItemRef>{};
  final connected = <String>{};

  /// People whose request the person declined.
  final declined = <String>{};

  /// In the order they were saved.
  final saved = <ItemRef>{};

  /// Notifications that were not read yet, see `DemoNotificationRepository`.
  final unread = <String>{};
  final blocked = <String>{};

  /// The person's own WE CAN NOW session as it was last changed, whom they
  /// are meeting in it, and what they last said in one.
  NowSession? ownSession;
  String? meeting;
  NowChoices? nowChoices;

  /// People who wait for an answer to their invitation.
  final waiting = <String>{};

  /// Sessions the person asked to join.
  final invited = <String>{};

  /// The own session with the people who still wait. Blocking whom one is
  /// meeting hides the session, as on the backend.
  NowSession? get nowSession {
    final session = ownSession;
    if (session == null) return null;
    final isBlocked = blocked.contains(meeting);
    return NowSession(
      id: session.id,
      status: isBlocked ? NowStatus.paused : session.status,
      endsAt: session.endsAt,
      category: session.category,
      waitingInvitations: waiting.difference(blocked).length,
      matchedName: isBlocked ? null : session.matchedName,
      matchedPhoto: isBlocked ? null : session.matchedPhoto,
    );
  }
}
