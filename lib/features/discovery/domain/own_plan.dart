import 'package:we_can/features/discovery/domain/photo_links.dart';

/// The two kinds of record that count as a plan.
enum PlanType { activity, event }

/// What the person has to do with a plan, as the backend names it.
enum PlanRole {
  host,
  accepted,
  pending,
  invited,
  organizer,
  registered;

  /// Whether the plan is certain. A request that waits for an answer and an
  /// open invitation are not plans yet.
  bool get isIn => switch (this) {
    host || accepted || organizer || registered => true,
    pending || invited => false,
  };
}

/// An activity or event the person takes part in.
final class OwnPlan {
  const OwnPlan({
    required this.id,
    required this.type,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.isPublished,
    required this.role,
    this.cover,
    this.hostPhoto,
  });

  final String id;
  final PlanType type;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;

  /// False for a draft, an event that staff still check, and anything that
  /// was cancelled.
  final bool isPublished;
  final PlanRole role;

  /// The event's cover. The card is a plain colour without one.
  final PhotoLinks? cover;

  /// The host's face, for an activity.
  final PhotoLinks? hostPhoto;

  /// The certain plans among [plans] that are not over at [now], soonest
  /// first, and at most [limit] of them.
  static List<OwnPlan> upcoming(
    Iterable<OwnPlan> plans, {
    required DateTime now,
    required int limit,
  }) {
    final certain = [
      for (final plan in plans)
        if (plan.isPublished && plan.role.isIn && plan.endsAt.isAfter(now))
          plan,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return certain.take(limit).toList(growable: false);
  }
}
