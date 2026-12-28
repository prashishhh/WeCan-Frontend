import 'package:we_can/features/discovery/domain/item_ref.dart';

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
}

/// A community the person belongs to, or an opportunity they applied for.
/// The backend's own lists hold less than a card: no picture and no
/// category.
final class OwnEntry {
  const OwnEntry({
    required this.ref,
    required this.title,
    required this.standing,
  });

  /// The page it opens. For an application this is the opportunity.
  final ItemRef ref;
  final String title;
  final OwnStanding standing;
}
