import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_community.dart';
import 'package:we_can/features/discovery/data/demo_community_samples.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_text_check.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_maker.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/community_posts.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Posts, people and changes of the sample communities, with the backend's
/// refusals. Nobody is told anything, a picked picture stays on the phone,
/// and nobody ever finishes the team's check.
final class DemoCommunityRepository
    implements CommunityPosts, CommunityPeople, CommunityMaker {
  DemoCommunityRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  static const _me = DemoGroups.own;
  static const _postsADay = 20;
  static const _repliesADay = 100;

  /// What was already written, by the id the app gave it.
  final _written = <String>{};
  final _postTimes = <DateTime>[];
  final _replyTimes = <DateTime>[];

  /// When the person last made a community.
  DateTime? _madeAt;

  DateTime get _now => _discovery.clock();

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );
  static const _roleRequired = AppException(
    AppFailure.forbidden,
    statusCode: 403,
    code: 'role_required',
  );
  static const _tooMany = AppException(
    AppFailure.rateLimited,
    statusCode: 429,
    code: 'rate_limited',
  );

  static ListPage<T> _page<T>(List<T> all, String? cursor) {
    final start = int.tryParse(cursor ?? '') ?? 0;
    final end = start + ListPage.size;
    return ListPage(
      all.skip(start).take(ListPage.size).toList(),
      nextCursor: end < all.length ? '$end' : null,
    );
  }

  DemoCommunity _find(String id) => _discovery.communities[id] ?? (throw _gone);

  static CommunityRole? _roleIn(DemoCommunity community) =>
      switch (community.people[_me]) {
        (list: CommunityPeopleList.accepted, :final role, since: _) => role,
        _ => null,
      };

  static void _needOpen(DemoCommunity community) {
    switch (community.status) {
      case CommunityStatus.active:
        return;
      case CommunityStatus.readOnly:
        throw _refuse('read_only');
      case CommunityStatus.closed:
        throw _refuse('community_closed');
      case CommunityStatus.waitingForCheck:
        throw _refuse('waiting_for_check');
      case CommunityStatus.draft:
        throw _refuse('not_open');
    }
  }

  /// A community the person may manage, as the owner or with [role].
  DemoCommunity _managed(
    String id, {
    CommunityRole role = CommunityRole.admin,
    bool isOpen = true,
  }) {
    final community = _find(id);
    final own = _roleIn(community);
    if (own == null) throw _gone;
    if (own.index < role.index) throw _roleRequired;
    if (isOpen) _needOpen(community);
    return community;
  }

  bool _isThere(String userId) =>
      !_discovery.participation.blocked.contains(userId);

  PlanPerson _person(String id) => DemoGroups(_discovery).person(id);

  // Posts.

  /// The community the person may read [postId] in, and the post.
  (DemoCommunity, DemoPost) _post(String postId) {
    for (final community in _discovery.communities.values) {
      for (final post in community.posts) {
        if (post.id == postId && _isThere(post.author)) {
          _needReader(community);
          return (community, post);
        }
      }
    }
    throw _gone;
  }

  void _needReader(DemoCommunity community) {
    if (_roleIn(community) == null &&
        community.form.visibility != CommunityVisibility.public) {
      throw _gone;
    }
  }

  bool _canDelete(DemoCommunity community, DemoPost post) =>
      post.text != null &&
      (post.author == _me || (_roleIn(community)?.canModerate ?? false));

  CommunityPost _shown(DemoCommunity community, DemoPost post) => CommunityPost(
    id: post.id,
    communityId: community.id,
    writtenAt: post.writtenAt,
    replies: post.replies.where((one) => _isThere(one.author)).length,
    author: post.text == null ? null : _person(post.author),
    text: post.text,
    canDelete: _canDelete(community, post),
  );

  @override
  Future<ListPage<CommunityPost>> posts(
    String communityId, {
    String? cursor,
  }) async {
    await _wait();
    final community = _find(communityId);
    _needReader(community);
    return _page([
      for (final post in community.posts)
        if (_isThere(post.author)) _shown(community, post),
    ], cursor);
  }

  @override
  Future<CommunityPost> post(String postId) async {
    await _wait();
    final (community, post) = _post(postId);
    return _shown(community, post);
  }

  @override
  Future<ListPage<CommunityReply>> replies(
    String postId, {
    String? cursor,
  }) async {
    await _wait();
    final (community, post) = _post(postId);
    return _page([
      for (final reply in post.replies)
        if (_isThere(reply.author))
          CommunityReply(
            id: reply.id,
            writtenAt: reply.writtenAt,
            author: reply.text == null ? null : _person(reply.author),
            text: reply.text,
            canDelete: _canDelete(community, reply),
          ),
    ], cursor);
  }

  void _needWriter(DemoCommunity community) {
    if (_roleIn(community) == null) throw _gone;
    _needOpen(community);
    _discovery.needProfile();
  }

  /// Refuses a text beyond [aDay] of its kind within 24 hours.
  void _count(List<DateTime> times, int aDay) {
    times.removeWhere((one) => _now.difference(one) >= _day);
    if (times.length >= aDay) throw _tooMany;
    times.add(_now);
  }

  static const _day = Duration(days: 1);

  @override
  Future<String> writePost(
    String communityId, {
    required String clientPostId,
    required String text,
  }) async {
    await _wait();
    final community = _find(communityId);
    _needWriter(community);
    if (_written.contains(clientPostId)) return clientPostId;
    _count(_postTimes, _postsADay);
    _written.add(clientPostId);
    community.posts.insert(
      0,
      DemoPost(
        id: clientPostId,
        author: _me,
        writtenAt: _now,
        text: text.trim(),
      ),
    );
    return clientPostId;
  }

  @override
  Future<String> writeReply(
    String postId, {
    required String clientReplyId,
    required String text,
  }) async {
    await _wait();
    final (community, post) = _post(postId);
    _needWriter(community);
    if (_written.contains(clientReplyId)) return clientReplyId;
    if (post.text == null) throw _refuse('post_deleted');
    _count(_replyTimes, _repliesADay);
    _written.add(clientReplyId);
    post.replies.add(
      DemoPost(
        id: clientReplyId,
        author: _me,
        writtenAt: _now,
        text: text.trim(),
      ),
    );
    return clientReplyId;
  }

  @override
  Future<void> deletePost(String postId) async {
    await _wait();
    final (community, post) = _post(postId);
    if (post.text == null) return;
    if (!_canDelete(community, post)) throw _roleRequired;
    if (post.replies.isEmpty) {
      community.posts.remove(post);
    } else {
      post.text = null;
    }
  }

  @override
  Future<void> deleteReply(String replyId) async {
    await _wait();
    for (final community in _discovery.communities.values) {
      for (final post in community.posts) {
        for (final reply in post.replies) {
          if (reply.id != replyId) continue;
          if (reply.text == null) return;
          if (!_canDelete(community, reply)) throw _roleRequired;
          reply.text = null;
          return;
        }
      }
    }
    throw _gone;
  }

  @override
  Future<void> markRead(String communityId, String postId) async =>
      _find(communityId).newPosts = 0;

  // People.

  @override
  Future<ListPage<CommunityMember>> members(
    String communityId,
    CommunityPeopleList list, {
    String? cursor,
  }) async {
    await _wait();
    final community = _find(communityId);
    final role = _roleIn(community);
    if (role == null) throw _gone;
    if (list != CommunityPeopleList.accepted && !role.canManage) {
      throw _roleRequired;
    }
    final named = [
      for (final MapEntry(key: id, :value) in community.people.entries)
        if (value.list == list && _isThere(id))
          CommunityMember(
            person: _person(id),
            role: value.role,
            since: value.since,
          ),
    ];
    if (list != CommunityPeopleList.accepted) return _page(named, cursor);
    named.sort((a, b) => b.role.index.compareTo(a.role.index));
    return _page([
      ...named,
      for (var i = 0; i < community.others; i++)
        CommunityMember(
          person: PlanPerson(userId: 'other-$i', name: _otherName(i)),
          role: CommunityRole.member,
          since: _now.subtract(Duration(days: i + 4)),
        ),
    ], cursor);
  }

  /// A name for each of many, told apart by an initial.
  static String _otherName(int i) {
    final name = demoOtherNames[i % demoOtherNames.length];
    final round = i ~/ demoOtherNames.length;
    return round == 0 ? name : '$name ${String.fromCharCode(64 + round)}.';
  }

  void _put(
    DemoCommunity community,
    String userId,
    CommunityPeopleList list, [
    CommunityRole role = CommunityRole.member,
  ]) => community.people[userId] = (list: list, role: role, since: _now);

  @override
  Future<void> accept(String communityId, String userId) async {
    await _wait();
    final community = _managed(communityId);
    if (community.people[userId]?.list != CommunityPeopleList.pending) {
      throw _refuse('request_closed');
    }
    _put(community, userId, CommunityPeopleList.accepted);
  }

  @override
  Future<void> decline(String communityId, String userId) async {
    await _wait();
    _managed(communityId).people.remove(userId);
  }

  @override
  Future<void> remove(
    String communityId,
    String userId, {
    bool ban = false,
  }) async {
    await _wait();
    final community = _managed(communityId);
    final member = community.people[userId];
    if (member != null && !_roleIn(community)!.canRemove(member.role)) {
      throw _roleRequired;
    }
    if (ban) {
      _put(community, userId, CommunityPeopleList.banned);
    } else {
      community.people.remove(userId);
    }
  }

  @override
  Future<void> changeRole(
    String communityId,
    String userId,
    CommunityRole role,
  ) async {
    await _wait();
    final community = _managed(communityId, role: CommunityRole.owner);
    final member = community.people[userId];
    if (member?.list != CommunityPeopleList.accepted) throw _gone;
    community.people[userId] = (
      list: member!.list,
      role: role,
      since: member.since,
    );
  }

  @override
  Future<void> invite(String communityId, String userId) async {
    await _wait();
    final community = _managed(communityId);
    switch (community.people[userId]?.list) {
      case CommunityPeopleList.accepted:
        throw _refuse('already_member');
      case CommunityPeopleList.pending:
        throw _refuse('request_already_waiting');
      case CommunityPeopleList.invited:
        throw _refuse('already_invited');
      case CommunityPeopleList.banned || null:
        _put(community, userId, CommunityPeopleList.invited);
    }
  }

  @override
  Future<void> handOver(String communityId, String userId) async {
    await _wait();
    final community = _managed(communityId, role: CommunityRole.owner);
    if (community.people[userId]?.list != CommunityPeopleList.accepted) {
      throw _gone;
    }
    _put(community, userId, CommunityPeopleList.accepted, CommunityRole.owner);
    _put(community, _me, CommunityPeopleList.accepted, CommunityRole.admin);
  }

  /// Joins, asks to, or accepts an invitation, as the backend decides.
  Future<void> join(String communityId) async {
    await _wait();
    final community = _find(communityId);
    final list = community.people[_me]?.list;
    if (list == CommunityPeopleList.accepted) return;
    _needOpen(community);
    _discovery.needProfile();
    _put(
      community,
      _me,
      list == CommunityPeopleList.invited ||
              community.form.joining == JoiningRule.open
          ? CommunityPeopleList.accepted
          : CommunityPeopleList.pending,
    );
  }

  /// Leaves, takes a request back or refuses an invitation.
  Future<void> leave(String communityId) async {
    await _wait();
    final community = _find(communityId);
    if (_roleIn(community) == CommunityRole.owner) {
      if (community.members > 1) throw _refuse('owner_must_transfer');
      community.status = CommunityStatus.closed;
    }
    community.people.remove(_me);
  }

  // Making and changing one.

  /// Refuses what the backend would refuse in the words.
  void _check(CommunityForm form) {
    _discovery.needProfile();
    for (final (field, text) in [
      ('name', form.name),
      ('description', form.description),
      ('rules', form.rules),
    ]) {
      if (!demoContactDetails.hasMatch(text)) continue;
      throw AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'contact_details_not_allowed',
        field: field,
      );
    }
  }

  @override
  Future<String> create(CommunityForm form) async {
    await _wait();
    _check(form);
    final last = _madeAt;
    if (last != null && _now.difference(last) < _day) throw _tooMany;
    _madeAt = _now;
    final id = 'community-${_discovery.communities.length + 1}';
    final community = DemoCommunity(id, form, status: CommunityStatus.draft);
    _put(community, _me, CommunityPeopleList.accepted, CommunityRole.owner);
    _discovery.communities[id] = community;
    return id;
  }

  @override
  Future<bool> update(String communityId, CommunityForm form) async {
    await _wait();
    _check(form);
    final community = _managed(communityId, isOpen: false);
    if (community.status == CommunityStatus.draft) {
      community.form = form;
      return false;
    }
    _needOpen(community);
    final now = community.form;
    final waits = _needsCheck(now, form);
    community
      ..change = waits ? form : null
      ..form = waits
          ? now.copyWith(
              joining: form.joining,
              visibility: form.visibility.index > now.visibility.index
                  ? form.visibility
                  : null,
            )
          : form;
    return waits;
  }

  /// Whether the team looks at what is different. A stricter rule works at
  /// once.
  static bool _needsCheck(CommunityForm before, CommunityForm after) =>
      after.visibility.index < before.visibility.index ||
      after.copyWith(joining: before.joining, visibility: before.visibility) !=
          before;

  @override
  Future<CommunityStatus> publish(String communityId) async {
    await _wait();
    final community = _managed(
      communityId,
      role: CommunityRole.owner,
      isOpen: false,
    );
    community.refusal = null;
    return community.status = CommunityStatus.waitingForCheck;
  }

  @override
  Future<void> close(String communityId) async {
    await _wait();
    final community = _managed(
      communityId,
      role: CommunityRole.owner,
      isOpen: false,
    );
    if (community.status == CommunityStatus.draft) {
      _discovery.communities.remove(communityId);
    } else {
      community.status = CommunityStatus.closed;
    }
  }

  @override
  Future<void> setCover(String communityId, {required String path}) async {
    await _wait();
    final link = Uri.file(path).toString();
    _managed(communityId, isOpen: false).newCover = (
      links: PhotoLinks(
        small: link,
        large: link,
        expiresAt: _now.add(const Duration(hours: 1)),
      ),
      isRefused: false,
      refusal: null,
    );
  }

  @override
  Future<void> removeCover(String communityId) async {
    await _wait();
    _managed(communityId, isOpen: false)
      ..cover = null
      ..newCover = null;
  }
}
