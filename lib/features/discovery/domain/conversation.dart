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
    this.isGroup = false,
    this.person,
    this.groupTitle,
    this.reasons = const [],
    this.closesAt,
    this.unread = 0,
  });

  final String id;

  /// Whether it belongs to an activity instead of two people.
  final bool isGroup;

  /// The other one of the two. Null in a group, and once their account was
  /// deleted.
  final NowPerson? person;

  /// The title of the activity. Null when the person may not see it now.
  final String? groupTitle;
  final List<ChatReason> reasons;

  /// Whether it took messages when it was read. The backend never says why
  /// it does not, so nobody learns of a block.
  final bool canSend;

  /// When it stops taking messages, or null when no end is set.
  final DateTime? closesAt;
  final int unread;

  /// Whether it takes messages at [now]. The end is known ahead, so the
  /// page closes by itself.
  bool isOpenAt(DateTime now) =>
      canSend && !(closesAt?.isBefore(now) ?? false) && closesAt != now;
}
