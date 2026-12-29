import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community/community_menu.dart';
import 'package:we_can/features/discovery/presentation/community/community_words.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_frame.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_head.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_problem.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/post_row.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_actions.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';

/// The page of one community: what it is, what its members plan and write,
/// and the one step the person can take next.
class CommunityPage extends ConsumerStatefulWidget {
  const CommunityPage({
    required this.communityId,
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  final String communityId;

  /// The card that was tapped. It is shown while the page loads.
  final Community? preview;

  /// Opens a page over this one.
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends ConsumerState<CommunityPage>
    with ActionRunner, ItemActions {
  /// The newest post the backend knows the person has seen.
  String? _lastSeen;

  String get _id => widget.communityId;
  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemController get _controller =>
      ref.read(itemControllerProvider(itemRef).notifier);
  CommunityPostList get _posts =>
      ref.read(communityPostListProvider(_id).notifier);

  @override
  ItemRef get itemRef => ItemRef(ItemType.community, _id);

  @override
  void closePage() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() => _controller.reload();

  void _openPart(CommunityPart part) =>
      widget.onOpen(CommunityPartDestination(_id, part));

  Future<bool> _change(Future<void> Function(ItemRepository) send) =>
      run(() => _controller.change(send));

  Future<void> _join(CommunityDetails details) async {
    final joins = await confirmJoining(context, details: details);
    if (!joins || !mounted) return;
    if (!await _change((items) => items.join(itemRef))) return;
    unawaited(AppHaptics.success());
    ref
      ..invalidate(communityMemberListProvider)
      ..invalidate(communityPostListProvider(_id));
    final now = ref.read(itemControllerProvider(itemRef)).value?.details;
    if (now is CommunityDetails && now.isMember) {
      say(_strings.communityJoined(now.item.name));
    }
  }

  /// Leaves, takes a request back or refuses an invitation. A community of
  /// invited people is not there for others, so its page closes.
  Future<bool> _leave(CommunityDetails details) async {
    if (details.visibility != CommunityVisibility.inviteOnly) {
      return _change((items) => items.leave(itemRef));
    }
    final left = await run(
      () => ref.read(itemRepositoryProvider).leave(itemRef),
    );
    if (!left) return false;
    ref.invalidate(ownEntriesProvider);
    widget.onClose();
    return true;
  }

  Future<void> _takeBack(CommunityDetails details) async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.takeBackTitle,
      message: _strings.takeBackBody,
      confirmLabel: _strings.takeBackAction,
      cancelLabel: _strings.notNow,
    );
    if (sure && mounted) await _leave(details);
  }

  Future<void> _askToLeave(CommunityDetails details) async {
    final isOwner = details.isOwn && details.status == CommunityStatus.active;
    // An owner who is alone closes it by leaving, so that is what the
    // question is about.
    if (isOwner && details.item.members <= 1) return _close(details);
    if (isOwner) {
      final chooses = await showConfirmSheet(
        context,
        title: _strings.communityHandOverTitle,
        message: _strings.communityHandOverBody,
        confirmLabel: _strings.communityChoosePerson,
        cancelLabel: _strings.communityStay,
      );
      if (chooses && mounted) _openPart(CommunityPart.people);
      return;
    }
    final name = details.item.name;
    final sure = await showConfirmSheet(
      context,
      title: _strings.communityLeaveTitle(name),
      message: _strings.communityLeaveBody,
      confirmLabel: _strings.communityLeave,
      cancelLabel: _strings.communityStay,
    );
    if (!sure || !mounted) return;
    final left = _strings.communityLeft(name);
    if (await _leave(details) && mounted) say(left);
  }

  Future<void> _close(CommunityDetails details) async {
    final name = details.item.name;
    final sure = await showConfirmSheet(
      context,
      title: _strings.communityCloseTitle(name),
      message: _strings.communityCloseBody,
      confirmLabel: _strings.communityMenuClose,
      cancelLabel: _strings.communityKeepOpen,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final closed = await _change(
      (_) => ref.read(communityMakerProvider).close(_id),
    );
    if (closed) say(_strings.communityClosed(name));
  }

  /// Takes back what nobody else has seen.
  Future<void> _delete(CommunityDetails details) async {
    final name = details.item.name;
    final sure = await showConfirmSheet(
      context,
      title: _strings.communityDeleteTitle(name),
      message: _strings.communityDeleteBody,
      confirmLabel: _strings.communityDelete,
      cancelLabel: _strings.draftKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final deleted = await run(
      () => ref.read(communityMakerProvider).close(_id),
    );
    if (!deleted) return;
    ref.invalidate(ownEntriesProvider);
    say(_strings.communityDeleted(name));
    widget.onClose();
  }

  Future<void> _openMenu(CommunityDetails details, bool? isSaved) async {
    final choice = await showCommunityMenu(
      context,
      details: details,
      isSaved: isSaved,
    );
    if (!mounted) return;
    switch (choice) {
      case CommunityMenuChoice.people:
        _openPart(CommunityPart.people);
      case CommunityMenuChoice.invite:
        _openPart(CommunityPart.invite);
      case CommunityMenuChoice.edit:
        _openPart(CommunityPart.edit);
      case CommunityMenuChoice.about:
        _openPart(CommunityPart.about);
      case CommunityMenuChoice.plan:
        _makePlan(details);
      case CommunityMenuChoice.save:
        await toggleSaved();
      case CommunityMenuChoice.report:
        await reportItem();
      case CommunityMenuChoice.leave:
        await _askToLeave(details);
      case CommunityMenuChoice.close:
        await _close(details);
      case null:
        break;
    }
  }

  void _makePlan(CommunityDetails details) => widget.onOpen(
    MakePlanDestination(community: (id: _id, name: details.item.name)),
  );

  /// Tells the backend how far a member has read. It only counts new posts,
  /// so a failure is not worth a word.
  Future<void> _markRead(List<CommunityPost> posts) async {
    final newest = posts.firstOrNull?.id;
    if (newest == null || newest == _lastSeen) return;
    _lastSeen = newest;
    try {
      await ref.read(communityPostsProvider).markRead(_id, newest);
      if (mounted) ref.invalidate(ownEntriesProvider);
    } on AppException {
      _lastSeen = null;
    }
  }

  void _endWhenAsked(Object? error) {
    if (error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  Future<void> _refresh({required bool showsPosts}) async {
    ref
      ..invalidate(communityPlansProvider(_id))
      ..invalidate(communityMemberListProvider);
    unawaited(reload());
    if (!showsPosts) return;
    final worked = await _posts.refresh();
    if (!worked && mounted) say(_strings.refreshFailed);
  }

  @override
  Widget build(BuildContext context) {
    final provider = itemControllerProvider(itemRef);
    ref.listen(provider, (_, next) => _endWhenAsked(next.error));
    final state = ref.watch(provider);
    final data = state.value;
    if (data?.details case final CommunityDetails details) {
      return _page(details, data!.isSaved);
    }
    if (state.hasError && !state.isLoading) {
      return CommunityProblem(
        error: state.error,
        offline: _strings.communityOfflineBody,
        gone: _strings.communityGoneBody,
        onRetry: () => ref.invalidate(provider),
        onBack: widget.onClose,
      );
    }
    return _loading();
  }

  /// What the tapped card said already, until the rest is there.
  Widget _loading() {
    final preview = widget.preview;
    return CommunityFrame(
      cover: preview?.cover,
      toolbar: PlanToolbar(isStep: true, onClose: widget.onClose),
      list: (room) => PagedList<CommunityPost>(
        top: [room],
        sheetTop: _head(
          name: preview?.name ?? '',
          children: [
            if (preview != null)
              _Quiet(_strings.communityMembers(preview.members)),
            const SizedBox(height: AppSpacing.large),
          ],
        ),
        list: const AsyncLoading(),
        loading: const PostSkeleton(),
        itemBuilder: (_, _, _) => const SizedBox.shrink(),
        onRefresh: () async {},
        onLoadMore: ({again = false}) {},
        onFinishProfile: finishProfile,
      ),
    );
  }

  Widget _page(CommunityDetails details, bool? isSaved) {
    final showsPosts = details.showsPosts;
    final posts = communityPostListProvider(_id);
    final list = showsPosts
        ? ref.watch(posts)
        : const AsyncData(PagedItems<CommunityPost>(items: []));
    if (showsPosts) {
      ref.listen(posts, (_, next) {
        _endWhenAsked(next.error);
        if (details.isMember && !next.isLoading) {
          if (next.value case final loaded?) unawaited(_markRead(loaded.items));
        }
      });
    }
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final now = ref.watch(currentTimeProvider);
    final isUnseen =
        details.status == CommunityStatus.draft ||
        details.status == CommunityStatus.waitingForCheck;
    return CommunityFrame(
      cover: details.item.cover ?? details.newCover?.links,
      toolbar: PlanToolbar(
        isStep: true,
        onClose: widget.onClose,
        moreLabel: _strings.communityMenu(details.item.name),
        onMore: isUnseen ? null : () => _openMenu(details, isSaved),
      ),
      bottom: _bottom(details, text),
      list: (room) => PagedList<CommunityPost>(
        top: [room],
        sheetTop: _headOf(details, text),
        list: list,
        loading: const PostSkeleton(),
        problem: (error) =>
            PeopleProblem(error: error, onRetry: () => _posts.refresh()),
        empty: showsPosts ? _nothingYet(details) : null,
        itemBuilder: (context, post, _) => PostRow(
          key: ValueKey(post.id),
          post: post,
          when: text.since(post.writtenAt, now: now),
          onTap: () => widget.onOpen(PostDestination(post.id)),
        ),
        onRefresh: () => _refresh(showsPosts: showsPosts),
        onLoadMore: ({again = false}) {
          if (showsPosts) unawaited(_posts.loadMore(again: again));
        },
        onFinishProfile: finishProfile,
      ),
    );
  }

  Widget _head({required String name, required List<Widget> children}) =>
      PageInset(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.large),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (name.isNotEmpty) CommunityName(name),
              const SizedBox(height: AppSpacing.extraSmall),
              ...children,
            ],
          ),
        ),
      );

  Widget _headOf(CommunityDetails details, DiscoveryText text) => _head(
    name: details.item.name,
    children: switch (details.status) {
      CommunityStatus.draft => _unseen(
        details,
        line: _strings.communityDraftLine,
        note: details.refusal == null
            ? null
            : (_strings.communityRefusedTitle, details.refusal!),
      ),
      CommunityStatus.waitingForCheck => _unseen(
        details,
        line: _strings.communityWaitingLine,
        note: (_strings.communityWaitingTitle, _strings.communityWaitingBody),
      ),
      _ => [
        if (details.isMember)
          _faces(details)
        else ...[
          _Quiet(details.placeAndMembers(_strings)),
          const SizedBox(height: AppSpacing.smallMedium),
          _Words(details.description),
        ],
        if (!details.showsPosts) ...[
          const SizedBox(height: AppSpacing.large),
          _Quiet(_strings.communityMembersOnly),
        ],
        ?_nextPlan(details, text),
        const SizedBox(height: AppSpacing.large),
      ],
    },
  );

  /// A community that only its owner sees so far.
  List<Widget> _unseen(
    CommunityDetails details, {
    required String line,
    required (String, String)? note,
  }) => [
    _Quiet(line),
    const SizedBox(height: AppSpacing.mediumLarge),
    if (note != null) ...[
      CommunityNote(title: note.$1, message: note.$2),
      const SizedBox(height: AppSpacing.large),
    ],
    _Words(details.description),
    if (details.rules.isNotEmpty) ...[
      const SizedBox(height: AppSpacing.large),
      Semantics(
        header: true,
        child: Text(
          _strings.communityRules,
          style: AppTypography.title2
              .withWeight(FontWeight.w700)
              .style(Theme.of(context).colorScheme.onSurface),
        ),
      ),
      const SizedBox(height: AppSpacing.small),
      _Words(details.rules),
    ],
    const SizedBox(height: AppSpacing.large),
  ];

  Widget _faces(CommunityDetails details) {
    final members = ref.watch(
      communityMemberListProvider((
        communityId: _id,
        list: CommunityPeopleList.accepted,
      )),
    );
    return CommunityFaces(
      people: [
        for (final member in members.value?.items ?? const <CommunityMember>[])
          (name: member.person.name, photo: member.person.photo?.small),
      ],
      label: _strings.communityMembers(details.item.members),
      onTap: () => _openPart(CommunityPart.people),
    );
  }

  Widget? _nextPlan(CommunityDetails details, DiscoveryText text) {
    if (!details.showsPosts) return null;
    final plan = ref.watch(communityPlansProvider(_id)).value?.firstOrNull;
    final (title, startsAt) = switch (plan) {
      Activity(:final title, :final startsAt) => (title, startsAt),
      Event(:final title, :final startsAt) => (title, startsAt),
      _ => (null, null),
    };
    if (plan == null || title == null || startsAt == null) return null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.medium),
      child: NextCommunityPlan(
        when: text.dayAndTime(startsAt),
        title: title,
        allLabel: _strings.communityAllPlans,
        onOpen: () => widget.onOpen(ItemDestination(plan)),
        onAll: () => _openPart(CommunityPart.plans),
      ),
    );
  }

  Widget _nothingYet(CommunityDetails details) {
    final canWrite = details.canWrite;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.extraLarge),
      child: Column(
        spacing: AppSpacing.small,
        children: [
          Text(
            canWrite
                ? _strings.communityFirstTitle
                : _strings.communityNothingYet,
            textAlign: TextAlign.center,
            style: AppTypography.title1
                .withWeight(FontWeight.w700)
                .style(scheme.onSurface),
          ),
          if (canWrite) ...[
            Text(
              _strings.communityFirstBody,
              textAlign: TextAlign.center,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
            const SizedBox(height: AppSpacing.extraSmall),
            PillButton(
              label: _strings.plansMake,
              kind: PillKind.quiet,
              onTap: () => _makePlan(details),
            ),
          ],
        ],
      ),
    );
  }

  /// The one thing to do next, and how the person stands.
  List<Widget> _bottom(CommunityDetails details, DiscoveryText text) {
    switch (details.status) {
      case CommunityStatus.draft:
        return [
          _button(
            details.refusal == null
                ? _strings.draftEdit
                : _strings.communityEditAgain,
            () => _openPart(CommunityPart.draft),
          ),
          _quietButton(_strings.communityDelete, () => _delete(details)),
        ];
      case CommunityStatus.waitingForCheck:
        return [_quietButton(_strings.communityDelete, () => _delete(details))];
      case CommunityStatus.readOnly:
        final closesAt = details.closesAt;
        return [
          EdgeNote(
            closesAt == null
                ? _strings.communityOwnerlessSoon
                : _strings.communityOwnerless(text.date(closesAt)),
          ),
        ];
      case CommunityStatus.closed:
        return [
          EdgeNote(_strings.communityClosedNote),
          if (details.isMember)
            _quietButton(_strings.communityLeave, () => _askToLeave(details)),
        ];
      case CommunityStatus.active:
        return switch (details.membership) {
          MembershipStatus.accepted => [
            _WriteField(
              label: _strings.communityWrite,
              onTap: () => _openPart(CommunityPart.write),
            ),
          ],
          MembershipStatus.pending => [
            EdgeNote(_strings.communityAsked),
            _quietButton(_strings.peopleTakeBack, () => _takeBack(details)),
          ],
          MembershipStatus.invited => [
            EdgeNote(_strings.communityInvited),
            _button(_strings.offerJoin, () => _join(details)),
            _quietButton(_strings.communityNoThanks, () => _leave(details)),
          ],
          _ => [
            _button(
              details.joining == JoiningRule.open
                  ? _strings.offerJoin
                  : _strings.offerAskToJoin,
              () => _join(details),
            ),
          ],
        };
    }
  }

  Widget _button(String label, VoidCallback onPressed) =>
      WeCanButton(label: label, loading: isBusy, onPressed: onPressed);

  Widget _quietButton(String label, VoidCallback onPressed) => WeCanButton(
    label: label,
    kind: WeCanButtonKind.tonal,
    onPressed: isBusy ? null : onPressed,
  );
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.callout.style(AppPanelColors.of(context).secondary),
  );
}

class _Words extends StatelessWidget {
  const _Words(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.body.style(Theme.of(context).colorScheme.onSurface),
  );
}

/// Looks like a field and opens the page to write on.
class _WriteField extends StatelessWidget {
  const _WriteField({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.smallMedium,
        ),
        decoration: ShapeDecoration(
          color: colors.card,
          shape: const StadiumBorder(),
        ),
        child: Text(label, style: AppTypography.body.style(colors.secondary)),
      ),
    );
  }
}
