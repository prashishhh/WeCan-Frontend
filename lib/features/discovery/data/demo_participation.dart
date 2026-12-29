import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_opportunity.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// What the person did in the demo. The home page and the pages of single
/// things share it, so joining on one shows on the other. It is forgotten
/// when the app closes.
final class DemoParticipation {
  DemoParticipation({
    bool isNewcomer = false,
    DateTime Function() clock = DateTime.now,
  }) {
    if (isNewcomer) return;
    final now = clock();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    joined.addAll(const [
      ItemRef(ItemType.event, 'hike'),
      ItemRef(ItemType.community, 'cyclists'),
      ItemRef(ItemType.activity, joinedBefore),
    ]);
    asked.add(const ItemRef(ItemType.activity, 'football'));
    invitations.add(const ItemRef(ItemType.activity, 'water'));
    connected.addAll({
      'suman': ago(2),
      'riya': ago(4),
      'sunita': ago(31),
      'anil': ago(60),
    });
    received.addAll({
      'nima': (introduction: null, sentAt: ago(1)),
      'kiran': (
        introduction: 'Do you know a good trail for a first trek?',
        // A little less than two days are left.
        sentAt: now.subtract(const Duration(days: 12, hours: 3)),
      ),
    });
    applications.addAll({
      'study-group': DemoApplication(),
      'mural': DemoApplication(status: ApplicationStatus.accepted),
    });
    openApplicationChat('asha', ago(3));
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

  /// Requests to join that wait for an answer.
  final asked = <ItemRef>{};

  /// Activities whose host invited the person, until they answer.
  final invitations = <ItemRef>{};

  /// Whom the person is connected with, and since when.
  final connected = <String, DateTime>{};

  /// Connection requests that wait, by the other person.
  final received = <String, DemoRequest>{};
  final requested = <String, DemoRequest>{};

  /// People after a "no" to them or the end of a connection. They have no
  /// card for a while, but can still be asked.
  final parted = <String>{};

  /// What the person said about each card.
  final choices = <String, PersonChoice>{};

  /// Plans the person made, by their id.
  final made = <String, DemoPlan>{};

  /// What the person applied for, by the id of the opportunity.
  final applications = <String, DemoApplication>{};

  /// The opportunities the person made, the newest first.
  final opportunities = <String, DemoOpportunity>{};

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

  /// Opens the chat of two people after an application was accepted, or goes
  /// on with the one they have.
  void openApplicationChat(String userId, DateTime at) =>
      (chats[userId] ??= DemoChat(openedAt: at))
        ..isFromApplication = true
        ..wasLeft = false;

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

  /// Connects the two and opens their chat.
  void connect(String userId, DateTime since) {
    received.remove(userId);
    requested.remove(userId);
    choices.remove(userId);
    connected[userId] = since;
    (chats[userId] ??= DemoChat(openedAt: since)).wasLeft = false;
  }

  void ask(String userId, DateTime at, {String? introduction}) =>
      requested[userId] = (introduction: introduction, sentAt: at);

  /// Forgets everything between the two.
  void block(String userId) {
    blocked.add(userId);
    connected.remove(userId);
    received.remove(userId);
    requested.remove(userId);
    choices.remove(userId);
  }

  /// How the person stands with somebody. Requests and connections have the
  /// id of the other person here.
  ({ContactState state, String? contactId}) contactWith(String userId) {
    final state = connected.containsKey(userId)
        ? ContactState.connected
        : requested.containsKey(userId)
        ? ContactState.requestSent
        : received.containsKey(userId)
        ? ContactState.requestReceived
        : ContactState.none;
    return (
      state: state,
      contactId: state == ContactState.none ? null : userId,
    );
  }
}

/// A connection request of the demo that waits for its answer.
typedef DemoRequest = ({String? introduction, DateTime sentAt});

extension DemoRequestEnd on DemoRequest {
  DateTime get expiresAt => sentAt.add(ConnectionRequest.waits);
}
