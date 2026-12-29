import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies what is written in one community, the newest first.
final communityPostListProvider = AsyncNotifierProvider.autoDispose
    .family<CommunityPostList, PagedItems<CommunityPost>, String>(
      CommunityPostList.new,
      retry: (_, _) => null,
    );

class CommunityPostList extends PagedController<CommunityPost> {
  CommunityPostList(this.communityId);

  final String communityId;

  @override
  Future<ListPage<CommunityPost>> load(String? cursor) =>
      ref.read(communityPostsProvider).posts(communityId, cursor: cursor);

  @override
  PhotoLinks? photoOf(CommunityPost item) => item.author?.photo;

  @override
  String idOf(CommunityPost item) => item.id;
}

/// Which people of which community to load.
typedef CommunityPeopleQuery = ({String communityId, CommunityPeopleList list});

/// Supplies who is in a community, who asked, who was invited or banned.
final communityMemberListProvider = AsyncNotifierProvider.autoDispose
    .family<
      CommunityMemberList,
      PagedItems<CommunityMember>,
      CommunityPeopleQuery
    >(CommunityMemberList.new, retry: (_, _) => null);

class CommunityMemberList extends PagedController<CommunityMember> {
  CommunityMemberList(this.query);

  final CommunityPeopleQuery query;

  @override
  Future<ListPage<CommunityMember>> load(String? cursor) => ref
      .read(communityPeopleProvider)
      .members(query.communityId, query.list, cursor: cursor);

  @override
  PhotoLinks? photoOf(CommunityMember item) => item.person.photo;

  @override
  String idOf(CommunityMember item) => item.person.userId;
}

/// Supplies the coming activities and events of one community.
final communityPlansProvider = FutureProvider.autoDispose
    .family<List<DiscoveryItem>, String>(
      (ref, communityId) =>
          ref.watch(listRepositoryProvider).plansOf(communityId),
      retry: (_, _) => null,
    );
