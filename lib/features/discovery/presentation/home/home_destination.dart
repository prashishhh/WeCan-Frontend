import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';

/// The rows of the home page, in their order.
enum HomeSection {
  people(ItemType.person),
  activities(ItemType.activity),
  events(ItemType.event),
  communities(ItemType.community),
  places(ItemType.place),
  opportunities(ItemType.opportunity);

  const HomeSection(this.type);

  /// What the row, and the whole list behind it, holds.
  final ItemType type;
}

/// Where a tap on the home page leads. The page only names it; the app's
/// router decides which screen opens, so the page depends on no other.
sealed class HomeDestination {
  const HomeDestination();
}

/// The person's own profile and settings.
final class ProfileDestination extends HomeDestination {
  const ProfileDestination({this.photoWasApproved = false});

  /// Whether the news about the photo led here.
  final bool photoWasApproved;
}

/// The person's name and username.
final class NamesDestination extends HomeDestination {
  const NamesDestination();
}

/// The questions the profile still needs answered.
final class FinishProfileDestination extends HomeDestination {
  const FinishProfileDestination();
}

final class SavedDestination extends HomeDestination {
  const SavedDestination();
}

final class NotificationsDestination extends HomeDestination {
  const NotificationsDestination();
}

final class SearchDestination extends HomeDestination {
  const SearchDestination();
}

/// WE CAN NOW: who is free, and the person's own session.
final class NowDestination extends HomeDestination {
  const NowDestination();
}

/// Saying "I'm free".
final class NowStartDestination extends HomeDestination {
  const NowStartDestination();
}

/// Requests to meet. With a [requestId] it is that one alone.
final class NowRequestsDestination extends HomeDestination {
  const NowRequestsDestination({this.requestId});

  final String? requestId;
}

/// The whole list behind a row.
final class SectionDestination extends HomeDestination {
  const SectionDestination(this.section);

  final HomeSection section;
}

final class ItemDestination extends HomeDestination {
  const ItemDestination(this.item);

  final DiscoveryItem item;
}

/// The page of one thing of which only the name is known.
final class RefDestination extends HomeDestination {
  const RefDestination(this.ref);

  final ItemRef ref;
}

/// Connection requests, received and sent.
final class PeopleRequestsDestination extends HomeDestination {
  const PeopleRequestsDestination();
}

/// Whom to look for in People.
final class PeopleFilterDestination extends HomeDestination {
  const PeopleFilterDestination();
}

/// Finding one person by their username.
final class FindPersonDestination extends HomeDestination {
  const FindPersonDestination();
}

/// Two people are connected now.
final class ConnectedDestination extends HomeDestination {
  const ConnectedDestination({
    required this.name,
    required this.conversationId,
    this.photo,
    this.shared,
  });

  final String name;
  final String? photo;
  final String conversationId;

  /// What both like, in the middle of a sentence. Given after both chose
  /// "Connect" on the cards; null after a request was accepted.
  final String? shared;
}

/// A chat of the person.
final class ChatDestination extends HomeDestination {
  const ChatDestination(this.conversationId);

  final String conversationId;
}

/// What the team decided about the person's account or content.
final class NoticeDestination extends HomeDestination {
  const NoticeDestination(this.noticeId);

  final String noticeId;
}

/// The whole list of what a search finds. Null for [area] means all of
/// Nepal.
final class SearchListDestination extends HomeDestination {
  const SearchListDestination(this.section, {required this.text, this.area});

  final HomeSection section;
  final String text;
  final Area? area;
}

/// Something from the person's own lists.
final class OwnEntryDestination extends HomeDestination {
  const OwnEntryDestination(this.entry);

  final OwnEntry entry;
}

final class PlanDestination extends HomeDestination {
  const PlanDestination(this.plan);

  final OwnPlan plan;
}

/// The questions that make a new activity or event.
final class MakePlanDestination extends HomeDestination {
  const MakePlanDestination({this.community});

  /// The community it is made for. The person can still choose another.
  final PlanLink? community;
}

/// Everything the person takes part in.
final class PlansDestination extends HomeDestination {
  const PlansDestination();
}

/// The pages behind the page of a plan.
enum PlanPart {
  /// The questions, to change the answers.
  edit,

  /// The people of an activity: who asked, who is going, who is invited.
  requests,
  going,

  /// Inviting connections to an activity.
  invite,

  /// Who registered for the person's own event.
  guests,

  /// What the organizer wrote, and writing the next one.
  updates,
  newUpdate,

  /// The same, right after the event was cancelled.
  sayWhy,
  cover,
}

final class PlanPartDestination extends HomeDestination {
  const PlanPartDestination(this.plan, this.part);

  final ItemRef plan;
  final PlanPart part;
}

/// The questions that make a new community.
final class MakeCommunityDestination extends HomeDestination {
  const MakeCommunityDestination();
}

/// The pages behind the page of a community.
enum CommunityPart {
  about,

  /// Who is in it, and who waits for an answer.
  people,
  requests,

  /// Inviting connections.
  invite,

  /// Its activities and events.
  plans,

  /// Writing to everybody in it.
  write,

  /// The answers, to change them one by one.
  edit,
  cover,

  /// The questions of a draft.
  draft,
}

final class CommunityPartDestination extends HomeDestination {
  const CommunityPartDestination(this.communityId, this.part);

  final String communityId;
  final CommunityPart part;
}

/// What can be changed about a community, one by one.
enum CommunityAnswer { name, about, rules, kind, place, visibility, joining }

final class CommunityAnswerDestination extends HomeDestination {
  const CommunityAnswerDestination(this.communityId, this.answer);

  final String communityId;
  final CommunityAnswer answer;
}

/// Something written in a community, with the replies to it.
final class PostDestination extends HomeDestination {
  const PostDestination(this.postId);

  final String postId;
}
