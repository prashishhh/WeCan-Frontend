import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community_people/community_people_controllers.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_controllers.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_skeleton.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';

/// Invites connections to a community the person looks after.
class CommunityInvitePage extends ConsumerStatefulWidget {
  const CommunityInvitePage({
    required this.communityId,
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<CommunityInvitePage> createState() =>
      _CommunityInvitePageState();
}

class _CommunityInvitePageState extends ConsumerState<CommunityInvitePage>
    with ActionRunner {
  String get _id => widget.communityId;

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() async {
    ref
      ..invalidate(communityStandingsProvider(_id))
      ..invalidate(communityMemberListProvider);
    await ref
        .read(itemControllerProvider(ItemRef(ItemType.community, _id)).notifier)
        .reload();
  }

  Future<void> _invite(PlanPerson person) async {
    var list = CommunityPeopleList.invited;
    var isRefused = false;
    final worked = await run(() async {
      try {
        await ref.read(communityPeopleProvider).invite(_id, person.userId);
      } on AppException catch (error) {
        // Something happened meanwhile, and the row can say what.
        switch (error.code) {
          case 'already_member':
            list = CommunityPeopleList.accepted;
          case 'request_already_waiting':
            list = CommunityPeopleList.pending;
          // An open invitation is in the list already. This one was refused
          // not long ago, which is theirs to tell.
          case 'already_invited':
            isRefused = true;
          default:
            rethrow;
        }
      }
    });
    if (!worked || !mounted) return;
    if (isRefused) {
      return say(
        AppLocalizations.of(context).communityInviteWaits(person.name),
      );
    }
    unawaited(AppHaptics.success());
    ref.read(communityStandingsProvider(_id).notifier).put(person.userId, list);
    ref.invalidate(communityMemberListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    for (final provider in [
      connectionsProvider,
      communityStandingsProvider(_id),
    ]) {
      ref.listen(provider, (_, next) {
        if (next case AsyncValue<Object?>(
          error: AppException(failure: AppFailure.unauthorized),
        )) {
          widget.onSessionEnded();
        }
      });
    }
    final standings = ref.watch(communityStandingsProvider(_id));
    final list = ref.watch(connectionsProvider);
    final hasNobody =
        !list.isLoading &&
        list.value?.nextCursor == null &&
        (list.value?.items.isEmpty ?? false);
    return PagedListPage<PlanPerson>(
      header: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.extraSmall,
        ),
        child: RoundIconButton(
          icon: AppIcons.close,
          label: strings.close,
          onTap: widget.onClose,
        ),
      ),
      title: hasNobody ? null : strings.communityInviteTitle,
      subtitle: hasNobody
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.small),
              child: Text(
                strings.communityInviteBody,
                style: AppTypography.callout.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
            ),
      // Until both are there, a button could offer the wrong thing.
      list: standings.isLoading && !standings.hasValue
          ? const AsyncLoading()
          : list,
      loading: const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: PeopleSkeleton(),
      ),
      problem: (error) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: PeopleProblem(error: error, onRetry: _refresh),
      ),
      emptyText: null,
      lead: hasNobody
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpacing.huge),
              child: PageMessage(
                title: strings.inviteNobody,
                message: strings.communityInviteNobodyBody,
                actionLabel: strings.communityMeetPeople,
                onAction: () =>
                    widget.onOpen(const SectionDestination(HomeSection.people)),
              ),
            )
          : null,
      itemBuilder: (context, person, _) =>
          _row(person, standings.value?[person.userId], strings),
      onBack: null,
      onRefresh: _refresh,
      onLoadMore: ({again = false}) =>
          ref.read(connectionsProvider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(communityStandingsProvider(_id));
    final worked = await ref.read(connectionsProvider.notifier).refresh();
    if (!worked && mounted) {
      say(AppLocalizations.of(context).refreshFailed);
    }
  }

  Widget _row(
    PlanPerson person,
    CommunityPeopleList? list,
    AppLocalizations strings,
  ) {
    final username = person.username;
    final standing = switch (list) {
      CommunityPeopleList.pending => strings.inviteAsked,
      CommunityPeopleList.accepted => strings.communityRole('member'),
      CommunityPeopleList.invited => strings.inviteDone,
      CommunityPeopleList.banned || null => null,
    };
    return PersonRow(
      key: ValueKey(person.userId),
      name: person.name,
      line: username == null ? '' : '@$username',
      photo: person.photo?.small,
      onTap: username == null
          ? null
          : () => widget.onOpen(
              RefDestination(ItemRef(ItemType.person, person.userId)),
            ),
      actions: [
        if (standing != null)
          PersonStanding(standing)
        else
          PillButton(
            label: strings.communityMenuInvite,
            semanticLabel: strings.peopleAnswer(
              strings.communityMenuInvite,
              person.name,
            ),
            onTap: isBusy ? null : () => _invite(person),
          ),
      ],
    );
  }
}
