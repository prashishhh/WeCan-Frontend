import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';

/// Why two people may write to each other, with the backend's codes. A code
/// the app does not know is left out.
enum ChatReason {
  connection('connection'),
  nowInvitation('now_invitation'),
  application('application');

  const ChatReason(this.code);

  final String code;
}

/// A chat, without its messages. Two people have one, however they met. The
/// people of an activity share one as well.
final class Conversation {
  const Conversation({
    required this.id,
    required this.canSend,
    required this.lastActivityAt,
    this.isGroup = false,
    this.person,
    this.groupTitle,
    this.activityId,
    this.reasons = const [],
    this.closesAt,
    this.unread = 0,
    this.lastMessage,
    this.isMuted = false,
  });

  final String id;

  /// Whether it belongs to an activity instead of two people.
  final bool isGroup;

  /// The other one of the two. Null in a group, and once their account was
  /// deleted.
  final NowPerson? person;

  /// The title of the activity. Null when the person may not see it now.
  final String? groupTitle;

  /// The activity of a group. Null when the person may not open it now.
  final String? activityId;
  final List<ChatReason> reasons;

  /// Whether it took messages when it was read. The backend never says why
  /// it does not, so nobody learns of a block.
  final bool canSend;

  /// When it stops taking messages, or null when no end is set.
  final DateTime? closesAt;
  final int unread;

  /// Null while nobody wrote anything.
  final ChatMessage? lastMessage;

  /// Orders the list of all chats, the last active first.
  final DateTime lastActivityAt;

  /// Whether the phone stays silent about new messages. Only the person
  /// themselves knows; messages still arrive and count as unread.
  final bool isMuted;

  /// Names the page of the activity.
  ItemRef? get activity => switch (activityId) {
    final id? => ItemRef(ItemType.activity, id),
    null => null,
  };

  bool get isConnected => reasons.contains(ChatReason.connection);

  /// Whether it takes messages at [now]. The end is known ahead, so the
  /// page closes by itself.
  bool isOpenAt(DateTime now) =>
      canSend && !(closesAt?.isBefore(now) ?? false) && closesAt != now;
}
