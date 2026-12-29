import 'package:we_can/features/discovery/domain/plan_people.dart';

/// What a member wrote to everybody in a community.
final class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.communityId,
    required this.writtenAt,
    required this.replies,
    this.author,
    this.text,
    this.canDelete = false,
  });

  final String id;
  final String communityId;

  /// Null after the post was deleted. It stays as an empty place while it
  /// has replies.
  final PlanPerson? author;
  final String? text;
  final DateTime writtenAt;

  /// How many replies it has. The backend does not say from whom.
  final int replies;

  /// Whether the person wrote it or looks after the community.
  final bool canDelete;

  bool get isDeleted => text == null;

  /// The most characters of one.
  static const longest = 2000;

  /// The post with [replies], for the page that just sent or deleted one.
  CommunityPost withReplies(int replies) => CommunityPost(
    id: id,
    communityId: communityId,
    writtenAt: writtenAt,
    replies: replies < 0 ? 0 : replies,
    author: author,
    text: text,
    canDelete: canDelete,
  );
}

/// An answer to a [CommunityPost].
final class CommunityReply {
  const CommunityReply({
    required this.id,
    required this.writtenAt,
    this.author,
    this.text,
    this.canDelete = false,
  });

  final String id;

  /// Null, like [text], after it was deleted. The empty place stays, so the
  /// words of others keep their sense.
  final PlanPerson? author;
  final String? text;
  final DateTime writtenAt;
  final bool canDelete;

  bool get isDeleted => text == null;

  /// The most characters of one.
  static const longest = 1000;
}
