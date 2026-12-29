import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// Reads and writes what members of a community say to each other.
///
/// Failures are thrown as `AppException` with the backend's code. Texts are
/// private to whoever may read the community, so they are never logged.
abstract interface class CommunityPosts {
  /// The posts of a community, newest first.
  Future<ListPage<CommunityPost>> posts(String communityId, {String? cursor});

  Future<CommunityPost> post(String postId);

  /// The replies to a post, oldest first.
  Future<ListPage<CommunityReply>> replies(String postId, {String? cursor});

  /// Writes to everybody in the community. [clientPostId] is a random UUID
  /// made once for the post and repeated with every attempt, so that nothing
  /// is posted twice. Returns the id of the post.
  Future<String> writePost(
    String communityId, {
    required String clientPostId,
    required String text,
  });

  /// Answers a post, with a [clientReplyId] made as for a post.
  Future<String> writeReply(
    String postId, {
    required String clientReplyId,
    required String text,
  });

  /// Takes a text away for good.
  Future<void> deletePost(String postId);

  Future<void> deleteReply(String replyId);

  /// Notes that the person has read everything up to [postId]. Nobody else
  /// learns it.
  Future<void> markRead(String communityId, String postId);
}
