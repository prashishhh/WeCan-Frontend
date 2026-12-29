import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';

/// Who finds a plan. The codes are the backend's.
enum PlanVisibility {
  everyone('public'),

  /// Only the people its host invites. Events do not have it.
  invited('invite_only'),

  /// The members of the community it names.
  community('community');

  const PlanVisibility(this.code);

  final String code;
}

/// What is wrong with the time of a plan.
enum PlanTimeProblem { past, tooFar, endsTooEarly, tooLong, registrationEnds }

/// Something with a name that a plan refers to: a listed place or one of the
/// person's communities.
typedef PlanLink = ({String id, String name});

/// What the backend accepts for each kind of plan.
final class PlanLimits {
  const PlanLimits._({
    required this.description,
    required this.fewest,
    required this.most,
    required this.daysAhead,
    required this.daysLong,
  });

  factory PlanLimits.of(PlanType type) => switch (type) {
    PlanType.activity => _activity,
    PlanType.event => _event,
  };

  static const _activity = PlanLimits._(
    description: 1000,
    fewest: 2,
    most: 50,
    daysAhead: 90,
    daysLong: 7,
  );
  static const _event = PlanLimits._(
    description: 2000,
    fewest: 1,
    most: 1000,
    daysAhead: 180,
    daysLong: 14,
  );

  static const title = 80;
  static const place = 200;
  static const costNote = 140;
  static const link = 500;

  /// The most characters of the description.
  final int description;

  /// How many people fit. An activity counts its host, an event does not.
  final int fewest;
  final int most;

  /// How far ahead the start may be, and how long the plan may last.
  final int daysAhead;
  final int daysLong;
}

/// What the person has said about a plan they are making.
final class PlanForm {
  const PlanForm({
    required this.type,
    required this.clientId,
    required this.startsAt,
    required this.endsAt,
    required this.capacity,
    this.title = '',
    this.description = '',
    this.category,
    this.area,
    this.placeText = '',
    this.place,
    this.isPlacePublic = false,
    this.onlineLink = '',
    this.joining = JoiningRule.open,
    this.visibility = PlanVisibility.everyone,
    this.community,
    this.costNote = '',
    this.registrationEndsAt,
    this.savedId,
    this.wasSent = false,
    this.isChanged = false,
    this.isPublished = false,
  });

  final PlanType type;

  /// A random id that stays the same for this plan, so that sending it
  /// again after a lost answer never makes a second one.
  final String clientId;
  final String title;
  final String description;

  /// The code of its category.
  final String? category;
  final Area? area;
  final DateTime startsAt;
  final DateTime endsAt;

  /// Where to meet, in words. Empty while it is undecided.
  final String placeText;

  /// The listed place that [placeText] names, if it does.
  final PlanLink? place;

  /// Whether everyone sees the place, or only who is in. Everyone sees the
  /// place of an event.
  final bool isPlacePublic;

  /// For an event. Empty without one.
  final String onlineLink;
  final int capacity;

  /// For an activity.
  final JoiningRule joining;
  final PlanVisibility visibility;
  final PlanLink? community;

  /// For an activity. Information only: the app takes no money.
  final String costNote;

  /// For an event. Null means until the start.
  final DateTime? registrationEndsAt;

  /// The id of the draft on the backend, once its answer arrived.
  final String? savedId;

  /// Whether it was sent before, also when no answer arrived.
  final bool wasSent;

  /// Whether something changed since the backend last saved it.
  final bool isChanged;

  /// Whether others see the plan already, so that saving is all there is
  /// left to do.
  final bool isPublished;

  PlanLimits get limits => PlanLimits.of(type);

  bool get isEmpty => title.trim().isEmpty && description.trim().isEmpty;

  bool get hasWords =>
      title.trim().isNotEmpty &&
      description.trim().isNotEmpty &&
      category != null;

  /// What is wrong with the time, seen from [now]. Null when it is fine.
  PlanTimeProblem? timeProblem(DateTime now) {
    if (!startsAt.isAfter(now)) return PlanTimeProblem.past;
    if (startsAt.isAfter(now.add(Duration(days: limits.daysAhead)))) {
      return PlanTimeProblem.tooFar;
    }
    if (!endsAt.isAfter(startsAt)) return PlanTimeProblem.endsTooEarly;
    if (endsAt.difference(startsAt) > Duration(days: limits.daysLong)) {
      return PlanTimeProblem.tooLong;
    }
    final closes = registrationEndsAt;
    if (closes != null && (closes.isAfter(startsAt) || !closes.isAfter(now))) {
      return PlanTimeProblem.registrationEnds;
    }
    return null;
  }

  /// Whether the link, if there is one, can be opened by others. The backend
  /// takes nothing but a plain https address.
  bool get isLinkFine {
    final text = onlineLink.trim();
    if (text.isEmpty) return true;
    final link = Uri.tryParse(text);
    return link != null &&
        link.scheme == 'https' &&
        link.host.contains('.') &&
        link.userInfo.isEmpty &&
        !text.contains(RegExp(r'\s'));
  }

  /// An event needs a place or a link, an activity can leave it open.
  bool get hasWhere =>
      area != null &&
      isLinkFine &&
      (type == PlanType.activity ||
          placeText.trim().isNotEmpty ||
          onlineLink.trim().isNotEmpty);

  bool get hasWho =>
      capacity >= limits.fewest &&
      capacity <= limits.most &&
      (visibility != PlanVisibility.community || community != null);

  /// A copy with some answers changed. What can be taken back is wrapped, so
  /// that null can be told from no change.
  PlanForm copyWith({
    String? title,
    String? description,
    String? category,
    Area? area,
    DateTime? startsAt,
    DateTime? endsAt,
    String? placeText,
    ({PlanLink? value})? place,
    bool? isPlacePublic,
    String? onlineLink,
    int? capacity,
    JoiningRule? joining,
    PlanVisibility? visibility,
    ({PlanLink? value})? community,
    String? costNote,
    ({DateTime? value})? registrationEndsAt,
  }) => PlanForm(
    type: type,
    clientId: clientId,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    area: area ?? this.area,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    placeText: placeText ?? this.placeText,
    place: place == null ? this.place : place.value,
    isPlacePublic: isPlacePublic ?? this.isPlacePublic,
    onlineLink: onlineLink ?? this.onlineLink,
    capacity: capacity ?? this.capacity,
    joining: joining ?? this.joining,
    visibility: visibility ?? this.visibility,
    community: community == null ? this.community : community.value,
    costNote: costNote ?? this.costNote,
    registrationEndsAt: registrationEndsAt == null
        ? this.registrationEndsAt
        : registrationEndsAt.value,
    savedId: savedId,
    wasSent: wasSent,
    isChanged: true,
    isPublished: isPublished,
  );

  /// The same answers, just before they are sent.
  PlanForm sent() => _mark(savedId: savedId, isChanged: isChanged);

  /// The same answers, once the backend keeps them as [id].
  PlanForm saved(String id, {bool? isPublished}) =>
      _mark(savedId: id, isChanged: false, isPublished: isPublished);

  PlanForm _mark({
    required String? savedId,
    required bool isChanged,
    bool? isPublished,
  }) => PlanForm(
    type: type,
    clientId: clientId,
    title: title,
    description: description,
    category: category,
    area: area,
    startsAt: startsAt,
    endsAt: endsAt,
    placeText: placeText,
    place: place,
    isPlacePublic: isPlacePublic,
    onlineLink: onlineLink,
    capacity: capacity,
    joining: joining,
    visibility: visibility,
    community: community,
    costNote: costNote,
    registrationEndsAt: registrationEndsAt,
    savedId: savedId,
    wasSent: true,
    isChanged: isChanged,
    isPublished: isPublished ?? this.isPublished,
  );
}
