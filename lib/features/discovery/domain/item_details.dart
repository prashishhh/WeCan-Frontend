import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_offer.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Everything the page of one thing shows: its card and what only the page
/// tells.
sealed class ItemDetails {
  const ItemDetails();

  DiscoveryItem get item;

  /// Whether it belongs to the person who is looking. Nobody joins, saves
  /// for later or reports what is their own.
  bool get isOwn;

  /// What the page's button offers at [now], or null when there is nothing
  /// to offer. The backend checks everything again when it is pressed.
  ItemOffer? offer(DateTime now);
}

/// The answer to opening one thing.
final class ItemPageData {
  const ItemPageData({required this.details, required this.isSaved});

  final ItemDetails details;

  /// Whether the person who is looking saved it. Null for a person, who
  /// cannot be saved.
  final bool? isSaved;
}

/// Whether anybody can join, or the host or an admin answers each person.
enum JoiningRule { open, approval }

/// How the person who is looking stands with someone else.
enum ContactState { none, requestSent, requestReceived, connected }

final class PersonDetails extends ItemDetails {
  const PersonDetails({
    required this.item,
    required this.bio,
    required this.interests,
    required this.languages,
    required this.contact,
    this.requestId,
  });

  @override
  final Person item;
  final String bio;

  /// Names of all their interests.
  final List<String> interests;
  final List<String> languages;
  final ContactState contact;

  /// The waiting request, whoever sent it.
  final String? requestId;

  @override
  bool get isOwn => false;

  @override
  ItemOffer offer(DateTime now) => switch (contact) {
    ContactState.none => ItemOffer.connect,
    ContactState.requestSent => ItemOffer.requestSent,
    ContactState.requestReceived => ItemOffer.answerRequest,
    ContactState.connected => ItemOffer.connected,
  };
}

final class ActivityDetails extends ItemDetails {
  const ActivityDetails({
    required this.item,
    required this.hostId,
    required this.area,
    required this.description,
    required this.endsAt,
    required this.joining,
    required this.status,
    required this.hasMeetingPlace,
    this.canJoin = true,
    this.isPlacePublic = false,
    this.role,
    this.meetingPlace,
    this.costNote,
    this.conversationId,
    this.waiting = 0,
  });

  @override
  final Activity item;

  /// Whose plan it is. Tells the host apart among the members.
  final String hostId;
  final Area area;
  final String description;
  final DateTime endsAt;
  final JoiningRule joining;

  final PlanStatus status;
  final PlanRole? role;

  /// Whether joining would work now. The backend never says why it would
  /// not.
  final bool canJoin;

  /// Whether the host named a place to meet, also while only members may
  /// see which one.
  final bool hasMeetingPlace;

  /// Whether everyone sees the place, or only who is in.
  final bool isPlacePublic;

  /// Null when there is none, or when the person may not see it yet.
  final String? meetingPlace;

  /// Information only. The app takes no money.
  final String? costNote;

  /// The group chat. Null while there is none for the person.
  final String? conversationId;

  /// How many people wait for the answer of the host. Only the host has
  /// any.
  final int waiting;

  @override
  bool get isOwn => role == PlanRole.host;

  /// Whether the person sees who is going.
  bool get showsPeople => role?.isIn ?? false;

  @override
  ItemOffer? offer(DateTime now) {
    if (status == PlanStatus.cancelled) return ItemOffer.cancelled;
    if (status == PlanStatus.completed) return ItemOffer.over;
    if (isOwn) return status == PlanStatus.draft ? ItemOffer.publish : null;
    if (role == PlanRole.accepted) return ItemOffer.joinedActivity;
    if (role == PlanRole.pending) return ItemOffer.requestSent;
    if (!item.startsAt.isAfter(now)) return ItemOffer.started;
    if (item.seatsLeft == 0) return ItemOffer.full;
    // Somebody who was invited is in at once.
    if (role == PlanRole.invited) return ItemOffer.answerInvitation;
    if (!canJoin) return ItemOffer.notOpen;
    return joining == JoiningRule.open ? ItemOffer.join : ItemOffer.askToJoin;
  }
}

/// A cover that others do not see: the team is looking at it, or could not
/// use it. In that case [refusal] says why.
typedef NewCover = ({PhotoLinks links, bool isRefused, String? refusal});

final class EventDetails extends ItemDetails {
  const EventDetails({
    required this.item,
    required this.category,
    required this.area,
    required this.description,
    required this.endsAt,
    required this.organizerName,
    required this.status,
    required this.capacity,
    required this.registered,
    required this.isOnline,
    required this.registrationEndsAt,
    this.canRegister = true,
    this.newCover,
    this.refusal,
    this.hasWaitingChange = false,
    this.role,
    this.venue,
    this.onlineLink,
  });

  @override
  final Event item;
  final Area area;
  final String description;
  final String organizerName;
  final DateTime endsAt;
  final Choice category;

  final PlanStatus status;

  /// How many people fit, and how many registered. The organizer is not
  /// counted.
  final int capacity;
  final int registered;

  /// Whether registering would work now. The backend never says why it
  /// would not.
  final bool canRegister;

  /// The next three are for the organizer only.
  final NewCover? newCover;

  /// Why the team did not publish the event, or its last change.
  final String? refusal;

  /// Whether the team is looking at a change, while others see the event as
  /// it was.
  final bool hasWaitingChange;
  final PlanRole? role;
  final String? venue;

  /// Whether it has a link, also while the person may not see it.
  final bool isOnline;

  /// Only for the organizer and registered people. Staff checked it.
  final Uri? onlineLink;
  final DateTime registrationEndsAt;

  @override
  bool get isOwn => role == PlanRole.organizer;

  int get seatsLeft => registered >= capacity ? 0 : capacity - registered;

  /// Whether the person may read what the organizer writes.
  bool get showsUpdates => role?.isIn ?? false;

  @override
  ItemOffer? offer(DateTime now) {
    if (status == PlanStatus.cancelled) return ItemOffer.cancelled;
    if (status == PlanStatus.completed) return ItemOffer.over;
    if (isOwn) return status == PlanStatus.draft ? ItemOffer.publish : null;
    if (role == PlanRole.registered) return ItemOffer.registered;
    if (!item.startsAt.isAfter(now)) return ItemOffer.started;
    if (!registrationEndsAt.isAfter(now)) return ItemOffer.registrationClosed;
    if (seatsLeft == 0) return ItemOffer.full;
    return canRegister ? ItemOffer.register : ItemOffer.registrationClosed;
  }
}

/// How the person stands with a community.
enum MembershipStatus { accepted, pending, invited }

final class CommunityDetails extends ItemDetails {
  const CommunityDetails({
    required this.item,
    required this.description,
    required this.rules,
    required this.joining,
    required this.isActive,
    required this.isOwn,
    this.area,
    this.membership,
  });

  @override
  final Community item;
  final String description;
  final String rules;

  /// Null for a community of the whole country.
  final Area? area;
  final JoiningRule joining;

  /// False when it closed, or takes nobody in while it has no owner.
  final bool isActive;
  final MembershipStatus? membership;

  @override
  final bool isOwn;

  @override
  ItemOffer? offer(DateTime now) {
    if (isOwn) return null;
    if (membership == MembershipStatus.accepted) {
      return ItemOffer.joinedCommunity;
    }
    if (membership == MembershipStatus.pending) return ItemOffer.requestSent;
    if (!isActive) return ItemOffer.closed;
    return joining == JoiningRule.open || membership == MembershipStatus.invited
        ? ItemOffer.join
        : ItemOffer.askToJoin;
  }
}

/// What a place is known to have. One that is missing is unknown, so the
/// app never says that something is absent.
enum PlaceFacility { outdoorSeating, toilets, wheelchair, wifi }

/// Who made a picture. Its licence asks to show this with a link.
typedef PhotoCredit = ({String text, Uri url});

final class PlaceDetails extends ItemDetails {
  const PlaceDetails({
    required this.item,
    required this.latitude,
    required this.longitude,
    required this.facilities,
    required this.creditsOpenStreetMap,
    this.openingHours,
    this.coverCredit,
  });

  @override
  final Place item;

  /// For directions in the phone's own map app only.
  final double latitude;
  final double longitude;

  /// In OpenStreetMap's notation, such as "Mo-Fr 09:00-17:00".
  final String? openingHours;
  final List<PlaceFacility> facilities;
  final PhotoCredit? coverCredit;

  /// False for a place the team wrote down itself.
  final bool creditsOpenStreetMap;

  @override
  bool get isOwn => false;

  @override
  ItemOffer offer(DateTime now) => ItemOffer.directions;
}

enum WorkArrangement { inPerson, remote, both }

/// Where the person's application stands.
enum ApplicationStatus { pending, accepted, declined }

final class OpportunityDetails extends ItemDetails {
  const OpportunityDetails({
    required this.item,
    required this.description,
    required this.skills,
    required this.workArrangement,
    required this.isOpen,
    required this.isOwn,
    this.area,
    this.applicationId,
    this.application,
  });

  @override
  final Opportunity item;
  final String description;
  final List<Choice> skills;
  final WorkArrangement workArrangement;
  final Area? area;

  /// False once it closed.
  final bool isOpen;
  final String? applicationId;
  final ApplicationStatus? application;

  @override
  final bool isOwn;

  @override
  ItemOffer? offer(DateTime now) {
    if (isOwn) return null;
    return switch (application) {
      ApplicationStatus.pending => ItemOffer.applicationSent,
      ApplicationStatus.accepted => ItemOffer.applicationAccepted,
      ApplicationStatus.declined => ItemOffer.applicationDeclined,
      null => isOpen ? ItemOffer.apply : ItemOffer.closed,
    };
  }
}
