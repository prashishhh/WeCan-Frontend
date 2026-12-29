import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// How the person stands with something in one of their own lists.
enum OwnStanding {
  /// They run the community, or help to.
  runs,
  member,

  /// They asked to join and wait for an answer.
  asked,
  invited,

  /// They applied and wait for an answer.
  applied,

  /// Their own community that they did not send in yet, or got back.
  draft,

  /// The team looks at their community.
  checked,
}

/// A community the person belongs to, or an opportunity they applied for.
/// The backend's own lists hold less than a card.
final class OwnEntry {
  const OwnEntry({
    required this.ref,
    required this.title,
    required this.standing,
    this.waiting = 0,
    this.cover,
    this.newPosts = 0,
  });

  /// The page it opens. For an application this is the opportunity.
  final ItemRef ref;
  final String title;
  final OwnStanding standing;

  /// How many people wait for the person's answer.
  final int waiting;

  /// Null, with [newPosts] at 0, until the backend's list of communities
  /// has them.
  final PhotoLinks? cover;
  final int newPosts;
}
