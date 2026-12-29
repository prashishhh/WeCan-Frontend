import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// The two kinds of record that count as a plan.
enum PlanType {
  activity(ItemType.activity),
  event(ItemType.event);

  const PlanType(this.itemType);

  final ItemType itemType;

  /// Null for things that are no plans.
  static PlanType? of(ItemType type) =>
      values.where((plan) => plan.itemType == type).firstOrNull;
}

/// Where a plan stands. The names are the backend's codes in camel case.
enum PlanStatus {
  /// Only its host sees it.
  draft,

  /// Staff look at an event before others see it.
  waitingForCheck,
  published,

  /// It is over.
  completed,
  cancelled,
}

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

  /// Whether the plan is the person's own.
  bool get isOwn => this == host || this == organizer;
}

/// An activity or event the person takes part in.
final class OwnPlan {
  const OwnPlan({
    required this.id,
    required this.type,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.role,
    this.cover,
    this.hostName,
    this.hostPhoto,
    this.waiting = 0,
    this.going,
    this.capacity,
    this.conversationId,
  });

  final String id;
  final PlanType type;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;

  final PlanStatus status;
  final PlanRole role;

  /// The event's cover. The card is a plain colour without one.
  final PhotoLinks? cover;

  /// Who hosts the activity or organizes the event.
  final String? hostName;
  final PhotoLinks? hostPhoto;

  /// How many people wait for the person's answer. Only a host has any.
  final int waiting;

  /// How many are in, with the host of an activity, and how many fit. Null
  /// when the backend does not say.
  final int? going;
  final int? capacity;

  /// The group chat of an activity. Null while there is none for the
  /// person.
  final String? conversationId;

  /// Names its page.
  ItemRef get ref => ItemRef(type.itemType, id);

  /// Whether somebody waits for the person: a host who invited them, or
  /// people who want to join.
  bool get needsAnswer => role == PlanRole.invited || waiting > 0;

  /// The certain plans among [plans] that are not over at [now], soonest
  /// first, and at most [limit] of them.
  static List<OwnPlan> upcoming(
    Iterable<OwnPlan> plans, {
    required DateTime now,
    required int limit,
  }) {
    final certain = [
      for (final plan in plans)
        if (plan.status == PlanStatus.published &&
            plan.role.isIn &&
            plan.endsAt.isAfter(now))
          plan,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return certain.take(limit).toList(growable: false);
  }
}
