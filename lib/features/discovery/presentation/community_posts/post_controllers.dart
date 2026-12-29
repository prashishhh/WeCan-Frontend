import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies one post.
final postProvider = AsyncNotifierProvider.autoDispose
    .family<PostController, CommunityPost, String>(
      PostController.new,
      retry: (_, _) => null,
    );

class PostController extends AsyncNotifier<CommunityPost> {
  PostController(this.postId);

  final String postId;

  @override
  Future<CommunityPost> build() =>
      ref.read(communityPostsProvider).post(postId);

  /// Counts a reply that was just written, without loading the post again.
  void countReply() {
    final post = state.value;
    if (post != null) state = AsyncData(post.withReplies(post.replies + 1));
  }

  /// Loads the post again. What is on screen stays there when this fails.
  Future<void> reload() async {
    ref.invalidateSelf();
    try {
      await future;
    } on AppException {
      // The page says so when the post is gone.
    }
  }
}

/// Supplies the replies to one post, the oldest first.
final postRepliesProvider = AsyncNotifierProvider.autoDispose
    .family<PostReplies, PagedItems<CommunityReply>, String>(
      PostReplies.new,
      retry: (_, _) => null,
    );

class PostReplies extends PagedController<CommunityReply> {
  PostReplies(this.postId);

  final String postId;

  @override
  Future<ListPage<CommunityReply>> load(String? cursor) =>
      ref.read(communityPostsProvider).replies(postId, cursor: cursor);

  @override
  PhotoLinks? photoOf(CommunityReply item) => item.author?.photo;

  @override
  String idOf(CommunityReply item) => item.id;
}
