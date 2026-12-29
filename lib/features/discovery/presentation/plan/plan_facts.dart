import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_words.dart';

/// The details of an activity, in their order. Only what is known: a
/// missing answer leaves no empty line.
List<PlanFact> activityFacts(ActivityDetails details, DiscoveryText text) {
  final strings = text.strings;
  final item = details.item;
  final isDraft = details.status == PlanStatus.draft;
  final place = details.meetingPlace;
  return [
    if (!details.isOwn) _fact(strings.planHost, item.hostName),
    _fact(
      strings.planSeats,
      isDraft
          ? strings.planSeatsWithYou(item.capacity)
          : item.seatsLeft == 0
          ? strings.planSeatsTaken(item.capacity)
          : strings.planSeatsLeft(item.seatsLeft, item.capacity),
    ),
    _fact(
      strings.factWhere,
      place != null
          ? details.isOwn && !details.isPlacePublic
                ? strings.planOnlyMembersSee(place)
                : place
          : details.hasMeetingPlace
          ? strings.planMembersSee(details.area.name)
          : strings.planNoPlaceYet(details.area.name),
    ),
    _fact(strings.planUntil, text.until(item.startsAt, details.endsAt)),
    if (details.costNote case final note?) _fact(strings.factCost, note),
  ];
}

/// The details of an event, in their order.
List<PlanFact> eventFacts(EventDetails details, DiscoveryText text) {
  final strings = text.strings;
  final link = details.onlineLink;
  final isPublic =
      details.status != PlanStatus.draft &&
      details.status != PlanStatus.waitingForCheck;
  return [
    if (!details.isOwn) _fact(strings.planBy, details.organizerName),
    _fact(
      strings.planSeats,
      details.isOwn
          ? isPublic
                ? strings.planRegisteredOf(details.registered, details.capacity)
                : '${details.capacity}'
          : details.seatsLeft == 0
          ? strings.planSeatsTaken(details.capacity)
          : strings.planSeatsLeft(details.seatsLeft, details.capacity),
    ),
    if (details.venue case final venue?) _fact(strings.factWhere, venue),
    if (details.isOnline)
      (
        label: details.venue == null ? strings.factWhere : strings.factOnline,
        value: link == null
            ? strings.planOnlineLater
            : strings.planOnlineAt(link.host),
        link: link,
      ),
    _fact(strings.planUntil, text.until(details.item.startsAt, details.endsAt)),
  ];
}

/// The details of a plan that is still being made, as others will see them.
List<PlanFact> formFacts(PlanForm form, DiscoveryText text) {
  final strings = text.strings;
  final area = form.area?.name ?? '';
  final place = form.placeText.trim();
  final cost = form.costNote.trim();
  final isOnline = form.onlineLink.trim().isNotEmpty;
  final isActivity = form.type == PlanType.activity;
  return [
    _fact(isActivity ? strings.planHost : strings.planBy, strings.planHostYou),
    _fact(
      strings.planSeats,
      isActivity
          ? strings.planSeatsLeft(form.capacity - 1, form.capacity)
          : '${form.capacity}',
    ),
    if (!isActivity && place.isNotEmpty)
      _fact(strings.factWhere, place)
    else if (isActivity)
      _fact(
        strings.factWhere,
        place.isEmpty
            ? strings.planNoPlaceYet(area)
            : form.isPlacePublic
            ? place
            : strings.planMembersSee(area),
      ),
    if (!isActivity && isOnline)
      _fact(
        place.isEmpty ? strings.factWhere : strings.factOnline,
        strings.planOnlineLater,
      ),
    _fact(strings.planUntil, text.until(form.startsAt, form.endsAt)),
    if (isActivity && cost.isNotEmpty) _fact(strings.factCost, cost),
  ];
}

PlanFact _fact(String label, String value) =>
    (label: label, value: value, link: null);
