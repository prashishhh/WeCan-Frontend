import 'package:intl/intl.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// One labelled detail of a page. With a [link], a tap opens it.
typedef ItemFact = ({String label, String value, Uri? link});

/// What the person or team wrote about it. Places have no description.
String aboutOf(ItemDetails details) => switch (details) {
  PersonDetails(:final bio) => bio,
  ActivityDetails(:final description) ||
  EventDetails(:final description) ||
  CommunityDetails(:final description) ||
  OpportunityDetails(:final description) => description,
  PlaceDetails() => '',
};

/// The details below the description, in their order. Only what is known:
/// a missing answer leaves no empty line.
List<ItemFact> factsOf(ItemDetails details, DiscoveryText text) {
  final strings = text.strings;
  ItemFact? fact(String label, String? value, {Uri? link}) =>
      value == null || value.trim().isEmpty
      ? null
      : (label: label, value: value, link: link);
  return switch (details) {
    PersonDetails() => [
      ?fact(strings.factInterests, details.interests.join(', ')),
      ?fact(strings.factLanguages, details.languages.join(', ')),
    ],
    ActivityDetails(:final area, :final meetingPlace) => [
      ?fact(
        strings.factWhere,
        meetingPlace ??
            (details.hasMeetingPlace && details.role != PlanRole.accepted
                ? strings.activityPlaceHidden(area.name)
                : area.name),
      ),
      ?fact(strings.factCost, details.costNote),
    ],
    EventDetails(:final onlineLink) => [
      ?fact(
        strings.factWhere,
        details.venue ?? (details.isOnline ? null : details.area.name),
      ),
      if (onlineLink != null)
        ?fact(
          strings.factOnline,
          strings.eventOpenLink(onlineLink.host),
          link: onlineLink,
        )
      else if (details.isOnline)
        ?fact(strings.factOnline, strings.eventLinkHidden),
    ],
    CommunityDetails() => [?fact(strings.factRules, details.rules)],
    PlaceDetails(:final openingHours, :final facilities) => [
      ?fact(
        strings.factHours,
        openingHours == null ? null : text.openingHours(openingHours),
      ),
      ?fact(
        strings.factFacilities,
        _sentence(facilities.map((one) => strings.facility(one.name))),
      ),
    ],
    OpportunityDetails(:final area, :final skills) => [
      ?fact(strings.factWhere, switch (details.workArrangement) {
        WorkArrangement.remote => strings.workRemote,
        WorkArrangement.both when area != null => strings.workBoth(area.name),
        WorkArrangement.both => strings.workRemote,
        WorkArrangement.inPerson => area?.name,
      }),
      ?fact(strings.factSkills, skills.map((one) => one.name).join(', ')),
    ],
  };
}

/// "Toilets, outdoor seating": a list that starts with a capital.
String _sentence(Iterable<String> parts) =>
    toBeginningOfSentenceCase(parts.join(', '));

/// Who is behind it, or where it is, as one sentence.
String? byLineOf(ItemDetails details, DiscoveryText text) {
  final strings = text.strings;
  switch (details) {
    case PersonDetails(:final item):
      return item.sameArea
          ? strings.personInYourCity
          : strings.personLivesIn(item.area.name);
    case ActivityDetails(:final item):
      return details.isOwn
          ? strings.activityHostedByYou(item.going)
          : strings.activityHostedBy(
              item.hostName,
              strings.activitySeats(item.seatsLeft),
            );
    case EventDetails():
      return details.isOwn
          ? strings.eventOrganizedByYou
          : strings.eventOrganizedBy(details.organizerName);
    case CommunityDetails(:final area):
      return area == null
          ? strings.communityEverywhere
          : strings.communityIn(area.name);
    case PlaceDetails():
      return null;
    case OpportunityDetails(:final item):
      return strings.opportunityFrom(item.publisherName);
  }
}
