import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// What the person did in the demo. The home page and the pages of single
/// things share it, so joining on one shows on the other. It is forgotten
/// when the app closes.
final class DemoParticipation {
  DemoParticipation({bool isNewcomer = false}) {
    if (isNewcomer) return;
    joined.addAll(const [
      ItemRef(ItemType.event, 'hike'),
      ItemRef(ItemType.community, 'cyclists'),
      ItemRef(ItemType.activity, joinedBefore),
    ]);
    asked.add(const ItemRef(ItemType.activity, 'football'));
    invitations.add(const ItemRef(ItemType.activity, 'water'));
    connected.addAll(const ['riya', 'suman', 'priya', 'sunita', 'anil']);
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
      messageNotification,
    ]);
  }

  /// The activity whose card counts the person already.
  static const joinedBefore = 'sketching';

  /// Activities, events and communities the person is in.
  final joined = <ItemRef>{};

  /// Requests and applications that wait for an answer.
  final asked = <ItemRef>{};

  /// Activities whose host invited the person, until they answer.
  final invitations = <ItemRef>{};
  final connected = <String>{};

  /// People whose request the person declined.
  final declined = <String>{};

  /// Plans the person made, by their id.
  final made = <String, DemoPlan>{};

  /// The people of the person's own activities, see `DemoGroups`.
  final members = <String, Map<String, DemoMember>>{};

  /// What organizers wrote about their events, newest first.
  final updates = <String, List<EventUpdate>>{};

  /// In the order they were saved.
  final saved = <ItemRef>{};

  /// Notifications that were not read yet, see `DemoNotificationRepository`.
  final unread = <String>{};

  /// The unread message in the chat with [DemoChat.earlierFriend].
  static const messageNotification = 'messageReceived';

  /// Tells that a photo sent in the demo was approved.
  static const photoChecked = 'photoChecked';
  final blocked = <String>{};

  /// The person's own WE CAN NOW session as it was last changed, and what
  /// they last said in one.
  NowSession? ownSession;
  NowChoices? nowChoices;

  /// People who wait for an answer to their request.
  final waiting = <String>{};

  /// Sessions the person asked to meet in, with their note and the time.
  final invited = <String, ({String note, DateTime at})>{};

  /// Of those, the ones the person took back. They cannot be asked again.
  final cancelled = <String>{};

  /// The chats that were opened, by the person they are with.
  final chats = <String, DemoChat>{};

  /// Opens the chat of a meeting that ends at [endsAt], or moves its end.
  void openChat(String userId, {required DateTime endsAt}) =>
      (chats[userId] ??= DemoChat()).meetingEndsAt = endsAt;

  /// The own session with the people who still wait. Blocking whom one is
  /// meeting hides the session, as on the backend.
  NowSession? get nowSession {
    final session = ownSession;
    if (session == null) return null;
    final match = session.match;
    final isBlocked = match != null && blocked.contains(match.person.userId);
    return NowSession(
      id: session.id,
      status: isBlocked ? NowStatus.paused : session.status,
      details: session.details,
      waitingInvitations: waiting.difference(blocked).length,
      match: isBlocked ? null : match,
    );
  }

  /// How the person stands with somebody. [asksFirst] says who asked to
  /// connect before the demo began.
  NowContact contactWith(String userId, {required String asksFirst}) {
    if (connected.contains(userId)) {
      return (state: ContactState.connected, requestId: null);
    }
    if (asked.contains(ItemRef(ItemType.person, userId))) {
      return (state: ContactState.requestSent, requestId: userId);
    }
    return userId == asksFirst && !declined.contains(userId)
        ? (state: ContactState.requestReceived, requestId: userId)
        : (state: ContactState.none, requestId: null);
  }
}
