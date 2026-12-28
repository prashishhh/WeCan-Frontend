import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';

/// Where a person's own WE CAN NOW session stands.
enum NowStatus {
  /// Others can see it and ask to meet.
  active,

  /// Hidden, by its owner or because a plan was cancelled. The end time
  /// does not move.
  paused,

  /// A request was accepted and the two have a chat.
  matched,
}

/// Whom the person is meeting in their own session.
final class NowMatch {
  const NowMatch({
    required this.invitationId,
    required this.person,
    required this.contact,
    required this.conversationId,
  });

  final String invitationId;
  final NowPerson person;
  final NowContact contact;
  final String conversationId;
}

/// The person's own open session. It ends by itself at [endsAt].
final class NowSession with NowTime {
  const NowSession({
    required this.id,
    required this.status,
    required this.details,
    this.waitingInvitations = 0,
    this.match,
  });

  final String id;
  final NowStatus status;
  final NowDetails details;
  final int waitingInvitations;

  /// Null unless [status] is [NowStatus.matched].
  final NowMatch? match;

  @override
  DateTime get endsAt => details.endsAt;
}
