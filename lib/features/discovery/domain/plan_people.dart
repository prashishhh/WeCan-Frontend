import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Somebody in an activity or a community, or somebody the person is
/// connected with.
final class PlanPerson {
  const PlanPerson({
    required this.userId,
    required this.name,
    this.isYou = false,
    this.username,
    this.photo,
  });

  final String userId;
  final String name;

  /// Whether it is the person who is looking.
  final bool isYou;

  /// Without the "@". Null, like [photo], while they do not appear in
  /// People for whoever is looking.
  final String? username;
  final PhotoLinks? photo;
}

/// How somebody stands with an activity. The names are the backend's codes.
enum MemberStatus {
  /// They asked to join and wait for the host.
  pending,

  /// They are in. The host is one of them.
  accepted,

  /// The host invited them, and they have not answered.
  invited,
}

/// Somebody in an activity, or on the way into it.
final class PlanMember {
  const PlanMember({
    required this.person,
    required this.status,
    required this.since,
  });

  final PlanPerson person;
  final MemberStatus status;

  /// When they asked, were invited or got in.
  final DateTime since;
}

/// Somebody with a seat at an event. Its organizer sees the name and
/// nothing else.
final class EventGuest {
  const EventGuest({
    required this.userId,
    required this.name,
    required this.registeredAt,
  });

  final String userId;
  final String name;
  final DateTime registeredAt;
}

/// What an organizer wrote to everybody who registered.
final class EventUpdate {
  const EventUpdate({
    required this.id,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String text;
  final DateTime sentAt;

  /// The most characters of one.
  static const longest = 1000;

  /// How many an event can send within 24 hours.
  static const aDay = 5;
}
