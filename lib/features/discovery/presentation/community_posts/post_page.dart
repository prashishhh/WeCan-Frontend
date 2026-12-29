import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_composer.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community/community_menu.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_frame.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_head.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_problem.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/post_row.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_controllers.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_failure.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_menu.dart';
import 'package:we_can/features/discovery/presentation/community_posts/widgets/reply_row.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';

/// A reply written on this page. It stands under the others at once, and
/// stays there until the list has it.
class _OwnReply {
  _OwnReply({required this.text, required this.writtenAt});

  final clientId = newIdempotencyKey();
  final String text;
  final DateTime writtenAt;

  /// Known once the backend has it.
  String? id;
  var hasFailed = false;
}

/// One post of a community with the replies to it. Its words are the
/// headline.
class PostPage extends ConsumerStatefulWidget {
  const PostPage({
    required this.postId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String postId;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PostPage> createState() => _PostPageState();
}

class _PostPageState extends ConsumerState<PostPage>
    with ActionRunner, PersonSafety {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  final _own = <_OwnReply>[];

  static const _fieldLines = 5;
  static const _face = 48.0;

  String get _id => widget.postId;
  AppLocalizations get _strings => AppLocalizations.of(context);
  PostController get _post => ref.read(postProvider(_id).notifier);
  PostReplies get _replies => ref.read(postRepliesProvider(_id).notifier);

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  /// The post, and the community, which may not be open any more.
  @override
  Future<void> reload() async {
    final post = ref.read(postProvider(_id)).value;
    await _post.reload();
    if (post != null && mounted) await _community(post).reload();
  }

  ItemController _community(CommunityPost post) => ref.read(
    itemControllerProvider(ItemRef(ItemType.community, post.communityId))
        .notifier,
  );

  @override
  void afterBlock(String userId) {
    final post = ref.read(postProvider(_id)).value;
    if (post == null) return;
    ref.invalidate(communityPostListProvider(post.communityId));
    if (post.author?.userId == userId) return widget.onBack();
    ref.invalidate(postRepliesProvider(_id));
    unawaited(_post.reload());
  }

  // Replying.

  void _reply(String text) {
    _draft.clear();
    final reply = _OwnReply(text: text, writtenAt: ref.read(clockProvider)());
    setState(() => _own.add(reply));
    unawaited(_send(reply));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  /// Sends [reply] with the same id every time, so it arrives only once.
  Future<void> _send(_OwnReply reply) async {
    setState(() => reply.hasFailed = false);
    AppException? refusal;
    try {
      reply.id = await ref
          .read(communityPostsProvider)
          .writeReply(_id, clientReplyId: reply.clientId, text: reply.text);
    } on AppException catch (error) {
      refusal = error;
    }
    if (!mounted) return;
    if (refusal == null) {
      _post.countReply();
      _countInList();
      return setState(() {});
    }
    setState(() => reply.hasFailed = true);
    unawaited(AppHaptics.warning());
    final text = DiscoveryText(context, today: ref.read(todayProvider));
    final problem = postFailureText(
      refusal,
      _strings,
      text: text,
      now: ref.read(clockProvider)(),
    );
    if (problem == null) return explain(refusal);
    // "Not sent" says enough without a connection.
    if (refusal.failure == AppFailure.networkUnavailable ||
        refusal.failure == AppFailure.timeout) {
      return;
    }
    // Words that were refused go back to the field, to be changed.
    if (refusal.failure != AppFailure.rateLimited && _draft.text.isEmpty) {
      _draft.text = reply.text;
      setState(() => _own.remove(reply));
    }
    say(problem);
  }

  /// The list below this page shows the number of replies.
  void _countInList() {
    final post = ref.read(postProvider(_id)).value;
    if (post == null) return;
    final list = communityPostListProvider(post.communityId);
    if (!ref.read(list.exists)) return;
    ref
        .read(list.notifier)
        .change(
          (posts) => [
            for (final one in posts)
              if (one.id == post.id) post else one,
          ],
        );
  }

  // Menus.

  Future<void> _openMenu({
    required PlanPerson? author,
    required String text,
    required bool isReply,
    required bool canDelete,
    required Future<void> Function(ReportReason reason) report,
    required Future<void> Function() delete,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showPostMenu(
      context,
      author: author,
      isReply: isReply,
      canDelete: canDelete,
    );
    if (!mounted) return;
    switch (choice) {
      case PostChoice.profile:
        widget.onOpen(RefDestination(ItemRef(ItemType.person, author!.userId)));
      case PostChoice.copy:
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) say(_strings.postCopied);
      case PostChoice.report:
        await reportPerson(report);
      case PostChoice.block:
        await blockPerson(author!.name, author.userId);
      case PostChoice.delete:
        await delete();
      case null:
        break;
    }
  }

  Future<void> _openPostMenu(CommunityPost post) => _openMenu(
    author: post.author,
    text: post.text!,
    isReply: false,
    canDelete: post.canDelete,
    report: (reason) =>
        ref.read(safetyRepositoryProvider).reportPost(post.id, reason),
    delete: () => _deletePost(post),
  );

  Future<void> _openReplyMenu(CommunityReply reply) => _openMenu(
    author: reply.author,
    text: reply.text!,
    isReply: true,
    canDelete: reply.canDelete,
    report: (reason) =>
        ref.read(safetyRepositoryProvider).reportReply(reply.id, reason),
    delete: () => _deleteReply(reply),
  );

  static String _whose(PlanPerson? author) =>
      author?.isYou ?? false ? 'own' : 'other';

  Future<void> _deletePost(CommunityPost post) async {
    final hasReplies = post.replies > 0;
    final sure = await showConfirmSheet(
      context,
      title: _strings.postDeleteTitle(_whose(post.author)),
      message: hasReplies
          ? _strings.postDeleteBody
          : _strings.postDeleteBodyAlone,
      confirmLabel: _strings.postDelete,
      cancelLabel: _strings.draftKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final deleted = await run(
      () => ref.read(communityPostsProvider).deletePost(post.id),
    );
    if (!deleted || !mounted) return;
    ref.invalidate(communityPostListProvider(post.communityId));
    say(_strings.postDeleteDone);
    // Without replies nothing is left of it.
    if (!hasReplies) return widget.onBack();
    await _post.reload();
  }

  Future<void> _deleteReply(CommunityReply reply) async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.postDeleteReplyTitle(_whose(reply.author)),
      message: _strings.postDeleteBodyAlone,
      confirmLabel: _strings.postDelete,
      cancelLabel: _strings.draftKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final deleted = await run(
      () => ref.read(communityPostsProvider).deleteReply(reply.id),
    );
    if (!deleted || !mounted) return;
    setState(() => _own.removeWhere((one) => one.id == reply.id));
    await _replies.refresh();
  }

  Future<void> _join(CommunityDetails details) async {
    final joins = await confirmJoining(context, details: details);
    if (!joins || !mounted) return;
    final community = details.item.id;
    final joined = await run(
      () => ref
          .read(
            itemControllerProvider(ItemRef(ItemType.community, community))
                .notifier,
          )
          .change(
            (items) => items.join(ItemRef(ItemType.community, community)),
          ),
    );
    if (joined) unawaited(AppHaptics.success());
  }

  Future<void> _refresh() async {
    unawaited(_post.reload());
    final worked = await _replies.refresh();
    if (!worked && mounted) say(_strings.refreshFailed);
  }

  void _endWhenAsked(Object? error) {
    if (error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  // The page.

  @override
  Widget build(BuildContext context) {
    final provider = postProvider(_id);
    ref
      ..listen(provider, (_, next) => _endWhenAsked(next.error))
      ..listen(
        postRepliesProvider(_id),
        (_, next) => _endWhenAsked(next.error),
      );
    final state = ref.watch(provider);
    final post = state.value;
    if (post == null && state.hasError && !state.isLoading) {
      return CommunityProblem(
        error: state.error,
        offline: _strings.postOfflineBody,
        gone: _strings.postGoneBody,
        onRetry: () => ref.invalidate(provider),
        onBack: widget.onBack,
      );
    }
    final details = post == null ? null : ref.watchCommunity(post.communityId);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageBar(
              title: details?.item.name ?? '',
              onBack: widget.onBack,
              action: post == null || post.isDeleted
                  ? null
                  : RoundIconButton(
                      icon: AppIcons.more,
                      label: _strings.postMore(
                        writerName(post.author, _strings),
                      ),
                      onTap: () => _openPostMenu(post),
                    ),
            ),
            Expanded(child: _list(post)),
            ..._bottom(post, details),
          ],
        ),
      ),
    );
  }

  Widget _list(CommunityPost? post) {
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final now = ref.watch(currentTimeProvider);
    final replies = ref.watch(postRepliesProvider(_id));
    final ownPhoto = ref.watch(
      homeControllerProvider.select((home) => home.value?.ownPhoto),
    );
    final you = PlanPerson(
      userId: '',
      name: _strings.planHostYou,
      isYou: true,
      photo: ownPhoto == null
          ? null
          : PhotoLinks(small: ownPhoto, large: ownPhoto, expiresAt: now),
    );
    return PagedList<CommunityReply>(
      scrollController: _scroll,
      top: [
        if (post != null) SliverToBoxAdapter(child: _words(post, text, now)),
      ],
      list: post == null ? const AsyncLoading() : replies,
      loading: const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.screenEdge,
          vertical: AppSpacing.large,
        ),
        child: PostSkeleton(),
      ),
      problem: (error) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: PeopleProblem(error: error, onRetry: _replies.refresh),
      ),
      arrange: (items) {
        final known = {for (final item in items) item.id};
        return [
          ...items,
          for (final own in _own)
            if (!known.contains(own.id))
              CommunityReply(
                id: own.id ?? own.clientId,
                writtenAt: own.writtenAt,
                author: you,
                text: own.text,
                canDelete: own.id != null,
              ),
        ];
      },
      empty: post?.isDeleted ?? true
          ? null
          : PeopleMessage(
              title: _strings.postNoReplies,
              message: _strings.postNoRepliesBody,
            ),
      itemBuilder: (context, reply, _) {
        final own = _own
            .where((one) => one.clientId == reply.id && one.id == null)
            .firstOrNull;
        return ReplyRow(
          key: ValueKey(reply.id),
          reply: reply,
          when: own == null
              ? text.since(reply.writtenAt, now: now)
              : own.hasFailed
              ? ''
              : _strings.chatSending,
          onTap: own != null || reply.isDeleted
              ? null
              : () => _openReplyMenu(reply),
          onRetry: own != null && own.hasFailed ? () => _send(own) : null,
        );
      },
      onRefresh: _refresh,
      onLoadMore: ({again = false}) => _replies.loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  /// The post itself, and how many replied.
  Widget _words(CommunityPost post, DiscoveryText text, DateTime now) {
    final scheme = Theme.of(context).colorScheme;
    final author = post.author;
    final words = post.text;
    final writer = Row(
      spacing: AppSpacing.smallMedium,
      children: [
        LetterFace(
          photo: author?.photo?.small,
          name: writerName(author, _strings),
          size: _face,
        ),
        Expanded(
          child: WriterLine(
            name: writerName(author, _strings),
            when: text.since(post.writtenAt, now: now),
          ),
        ),
      ],
    );
    return PageInset(
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.medium,
          bottom: AppSpacing.medium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (words != null) ...[
              if (author == null || author.isYou || author.username == null)
                writer
              else
                Pressable(
                  onTap: () => widget.onOpen(
                    RefDestination(ItemRef(ItemType.person, author.userId)),
                  ),
                  radius: AppRadius.small,
                  child: writer,
                ),
              const SizedBox(height: AppSpacing.smallMedium),
            ],
            Text(
              words ?? _strings.postDeleted,
              // A long one is there to be read, not to be a headline.
              style: (words ?? '').length > _headline
                  ? AppTypography.body.style(scheme.onSurface)
                  : AppTypography.title1.style(
                      words == null
                          ? AppPanelColors.of(context).secondary
                          : leadColor(context),
                    ),
            ),
            if (post.replies > 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.extraLarge),
                child: Semantics(
                  header: true,
                  child: Text(
                    _strings.postRepliesTitle(post.replies),
                    style: AppTypography.title3
                        .withWeight(FontWeight.w700)
                        .style(scheme.onSurface),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The longest text that is set in large letters.
  static const _headline = 280;

  List<Widget> _bottom(CommunityPost? post, CommunityDetails? details) {
    if (post == null || details == null) return const [];
    if (post.isDeleted) {
      return [
        CommunityEdge(children: [EdgeNote(_strings.postNoMoreReplies)]),
      ];
    }
    if (details.canWrite) {
      return [
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
            child: ChatComposer(
              controller: _draft,
              maxLines: _fieldLines,
              longest: CommunityReply.longest,
              hint: _strings.postReplyHint,
              sendLabel: _strings.postReply,
              onSend: _reply,
            ),
          ),
        ),
      ];
    }
    if (details.status != CommunityStatus.active) {
      return [
        CommunityEdge(children: [EdgeNote(_strings.postNoMoreReplies)]),
      ];
    }
    return [
      CommunityEdge(
        children: [
          if (details.membership == MembershipStatus.pending)
            EdgeNote(_strings.communityAsked)
          else ...[
            EdgeNote(_strings.postMembersReply),
            WeCanButton(
              label:
                  details.joining == JoiningRule.open ||
                      details.membership == MembershipStatus.invited
                  ? _strings.offerJoin
                  : _strings.offerAskToJoin,
              loading: isBusy,
              onPressed: () => _join(details),
            ),
          ],
        ],
      ),
    ];
  }
}
