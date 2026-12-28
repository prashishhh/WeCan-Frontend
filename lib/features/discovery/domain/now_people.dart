import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Somebody else in WE CAN NOW.
final class NowPerson {
  const NowPerson({
    required this.userId,
    required this.name,
    required this.username,
    this.photo,
  });

  final String userId;
  final String name;

  /// Without the "@".
  final String username;
  final PhotoLinks? photo;
}

/// How the person stands with somebody. [requestId] names the connection
/// request while one waits for an answer.
typedef NowContact = ({ContactState state, String? requestId});

/// Somebody else who is free right now, and what they said about it.
final class FreePerson with NowTime {
  const FreePerson({
    required this.sessionId,
    required this.person,
    required this.contact,
    required this.details,
    this.isInvited = false,
  });

  final String sessionId;
  final NowPerson person;
  final NowContact contact;
  final NowDetails details;

  /// Whether the person asked them already. Each session can be asked once.
  final bool isInvited;

  @override
  DateTime get endsAt => details.endsAt;

  FreePerson asInvited() => FreePerson(
    sessionId: sessionId,
    person: person,
    contact: contact,
    details: details,
    isInvited: true,
  );
}

/// Which way a request went.
enum NowDirection { received, sent }

/// A request to meet during a session, from or to somebody. The backend
/// lists only those that wait or were accepted: a "no" is never shown.
final class NowInvitation with NowTime {
  const NowInvitation({
    required this.id,
    required this.direction,
    required this.person,
    required this.contact,
    required this.details,
    required this.sentAt,
    this.isAccepted = false,
    this.note = '',
    this.conversationId,
  });

  final String id;
  final NowDirection direction;

  /// The other one of the two.
  final NowPerson person;
  final NowContact contact;

  /// What the session says that the request is for.
  final NowDetails details;
  final DateTime sentAt;
  final bool isAccepted;

  /// What the sender wrote. May be empty.
  final String note;

  /// The chat of the two, once it is accepted.
  final String? conversationId;

  @override
  DateTime get endsAt => details.endsAt;
}
