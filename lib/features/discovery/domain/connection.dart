import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Two people who agreed to be in contact.
final class Connection {
  const Connection({
    required this.id,
    required this.person,
    required this.conversationId,
    required this.since,
  });

  final String id;

  /// The other one of the two.
  final PlanPerson person;
  final String conversationId;
  final DateTime since;
}

/// Which way a connection request went.
enum RequestDirection { received, sent }

/// A connection request that waits for its answer. An answered one is not
/// listed any more, and the sender is never told of a "no".
final class ConnectionRequest {
  const ConnectionRequest({
    required this.id,
    required this.person,
    required this.sentAt,
    required this.expiresAt,
    this.introduction,
  });

  final String id;

  /// The other one of the two.
  final PlanPerson person;

  /// What the sender wrote. Null when they wrote nothing.
  final String? introduction;
  final DateTime sentAt;
  final DateTime expiresAt;

  /// How long somebody has to answer, and how many a person can send within
  /// 24 hours.
  static const waits = Duration(days: 14);
  static const aDay = 20;

  /// The most characters of an introduction.
  static const longestIntroduction = 200;
}
