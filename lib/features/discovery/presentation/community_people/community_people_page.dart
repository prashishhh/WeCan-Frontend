import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/community_people/member_sheets.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/member_faces.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_layout.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// Who is in a community. Its owner and admins also answer requests here,
/// take invitations back and look after who may do what.
class CommunityPeoplePage extends ConsumerStatefulWidget {
  const CommunityPeoplePage({
    required this.communityId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    this.first = CommunityPeopleList.accepted,
    super.key,
  });

  final String communityId;

  /// Which list the owner and admins see first.
  final CommunityPeopleList first;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<CommunityPeoplePage> createState() =>
      _CommunityPeoplePageState();
}

class _CommunityPeoplePageState extends ConsumerState<CommunityPeoplePage>
    with ActionRunner, PersonSafety {
  late CommunityPeopleList _shown = widget.first;

  String get _id => widget.communityId;
  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemController get _community => ref.read(
    itemControllerProvider(ItemRef(ItemType.community, _id)).notifier,
  );

  CommunityMemberList _list(CommunityPeopleList list) => ref.read(
    communityMemberListProvider((communityId: _id, list: list)).notifier,
  );

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() async {
    ref.invalidate(communityMemberListProvider);
    await _community.reload();
  }

  @override
  void afterBlock(String userId) {
    ref.invalidate(communityPostListProvider(_id));
    unawaited(reload());
  }

  /// Sends one change about [person] and takes them off the list they are
  /// in when they leave it. Returns whether it worked.
  Future<bool> _send(
    PlanPerson person,
    Future<void> Function(CommunityPeople people) send, {
    bool leaves = true,
  }) async {
    final from = _shown;
    final worked = await run(() => send(ref.read(communityPeopleProvider)));
    if (!worked || !mounted) return false;
    if (leaves) {
      _list(from).change(
        (members) => [
          for (final member in members)
            if (member.person.userId != person.userId) member,
        ],
      );
    }
    for (final list in CommunityPeopleList.values) {
      // A long list keeps its place, without the one who left it.
      if (leaves && list == from) continue;
      ref.invalidate(
        communityMemberListProvider((communityId: _id, list: list)),
      );
    }
    await _community.reload();
    return true;
  }

  Future<void> _accept(PlanPerson person) async {
    if (await _send(person, (people) => people.accept(_id, person.userId))) {
      unawaited(AppHaptics.success());
    }
  }

  Future<bool> _ask({
    required String title,
    required String message,
    required String action,
    required String back,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: action,
      cancelLabel: back,
      isDanger: true,
    );
    return sure && mounted;
  }

  Future<void> _decline(PlanPerson person) async {
    if (await _ask(
      title: _strings.communityDeclineTitle(person.name),
      message: _strings.communityDeclineBody,
      action: _strings.communityNoThanks,
      back: _strings.peopleGoBack,
    )) {
      await _send(person, (people) => people.decline(_id, person.userId));
    }
  }

  Future<void> _takeBack(PlanPerson person) async {
    if (await _ask(
      title: _strings.peopleTakeBackTitle,
      message: _strings.peopleTakeBackBody(person.name),
      action: _strings.peopleTakeBack,
      back: _strings.peopleKeep,
    )) {
      await _send(person, (people) => people.remove(_id, person.userId));
    }
  }

  Future<void> _remove(PlanPerson person, {required bool bans}) async {
    if (await _ask(
      title: bans
          ? _strings.communityBanTitle(person.name)
          : _strings.peopleRemoveTitle(person.name),
      message: bans ? _strings.communityBanBody : _strings.communityRemoveBody,
      action: bans ? _strings.communityBan : _strings.peopleRemove,
      back: bans ? _strings.peopleGoBack : _strings.peopleKeep,
    )) {
      await _send(
        person,
        (people) => people.remove(_id, person.userId, ban: bans),
      );
    }
  }

  Future<void> _changeRole(CommunityMember member) async {
    final role = await chooseRole(context, member: member);
    if (role == null || !mounted) return;
    final person = member.person;
    final changed = await _send(
      person,
      (people) => people.changeRole(_id, person.userId, role),
      leaves: false,
    );
    if (changed && mounted) {
      say(_strings.communityRoleChanged(person.name, role.name));
    }
  }

  Future<void> _handOver(PlanPerson person) async {
    if (!await _ask(
      title: _strings.communityHandOverTo(person.name),
      message: _strings.communityHandOverToBody(person.name),
      action: _strings.communityHandOverConfirm,
      back: _strings.draftKeep,
    )) {
      return;
    }
    final handed = await _send(
      person,
      (people) => people.handOver(_id, person.userId),
      leaves: false,
    );
    if (handed && mounted) say(_strings.communityHandedOver(person.name));
  }

  Future<void> _openMemberMenu(
    CommunityMember member,
    CommunityDetails details,
  ) async {
    final person = member.person;
    final choice = await showMemberMenu(
      context,
      member: member,
      role: details.role ?? CommunityRole.member,
      isOpen: details.status == CommunityStatus.active,
    );
    if (!mounted) return;
    switch (choice) {
      case MemberChoice.profile:
        _openProfile(person);
      case MemberChoice.role:
        await _changeRole(member);
      case MemberChoice.handOver:
        await _handOver(person);
      case MemberChoice.report:
        await reportPerson(
          (reason) => ref
              .read(safetyRepositoryProvider)
              .report(ItemRef(ItemType.person, person.userId), reason),
        );
      case MemberChoice.remove:
        await _remove(person, bans: false);
      case MemberChoice.ban:
        await _remove(person, bans: true);
      case MemberChoice.block:
        await blockPerson(person.name, person.userId);
      case null:
        break;
    }
  }

  void _openProfile(PlanPerson person) =>
      widget.onOpen(RefDestination(ItemRef(ItemType.person, person.userId)));

  /// Without a username they do not appear in People, so there is no
  /// profile to open.
  VoidCallback? _profileOf(PlanPerson person) =>
      person.isYou || person.username == null
      ? null
      : () => _openProfile(person);

  @override
  Widget build(BuildContext context) {
    final details = ref.watchCommunity(_id);
    return details == null
        ? CommunityPending(
            communityId: _id,
            onBack: widget.onBack,
            onSessionEnded: widget.onSessionEnded,
          )
        : _people(details);
  }

  Widget _people(CommunityDetails details) {
    final canManage = details.canManage;
    final shown = canManage ? _shown : CommunityPeopleList.accepted;
    final provider = communityMemberListProvider((
      communityId: _id,
      list: shown,
    ));
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final members = ref.watch(
      communityMemberListProvider((
        communityId: _id,
        list: CommunityPeopleList.accepted,
      )),
    );
    final list = ref.watch(provider);
    final isAnswering =
        shown == CommunityPeopleList.pending &&
        (list.value?.items.isNotEmpty ?? false);
    return PeopleLayout<CommunityMember>(
      bar: PageBar(
        title: details.item.name,
        onBack: widget.onBack,
        onPanel: true,
      ),
      headline: _strings.communityMembers(details.item.members),
      faces: MemberFaces(
        people: [
          for (final member
              in members.value?.items ?? const <CommunityMember>[])
            (name: member.person.name, photo: member.person.photo?.small),
        ],
      ),
      chips: canManage ? _chips(details) : null,
      list: list,
      lead:
          shown == CommunityPeopleList.banned &&
              (list.value?.items.isNotEmpty ?? false)
          ? PeopleNote(_strings.communityBannedNote)
          : null,
      empty: switch (shown) {
        CommunityPeopleList.pending => PeopleMessage(
          title: _strings.peopleNoRequests,
          message: _strings.peopleNoRequestsBody,
        ),
        CommunityPeopleList.invited => PeopleMessage(
          title: _strings.peopleNobodyInvited,
          message: _strings.peopleNobodyInvitedBody,
        ),
        CommunityPeopleList.banned => PeopleMessage(
          title: _strings.communityNobodyBanned,
        ),
        // The person is always in it.
        CommunityPeopleList.accepted => null,
      },
      itemBuilder: (context, member, _) => switch (shown) {
        CommunityPeopleList.pending => _request(member),
        CommunityPeopleList.accepted => _member(member, details),
        CommunityPeopleList.invited => _invited(member),
        CommunityPeopleList.banned => _banned(member),
      },
      button: canManage && !isAnswering
          ? (
              label: _strings.communityMenuInvite,
              onTap: () => widget.onOpen(
                CommunityPartDestination(_id, CommunityPart.invite),
              ),
            )
          : null,
      onRefresh: _refresh,
      onLoadMore: ({again = false}) => _list(shown).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _chips(CommunityDetails details) => ChoiceChips<CommunityPeopleList>(
    label: _strings.peopleWhich,
    options: [
      (
        CommunityPeopleList.pending,
        _strings.peopleRequests(details.waitingRequests),
      ),
      (CommunityPeopleList.accepted, _strings.communityMembersTab),
      (CommunityPeopleList.invited, _strings.peopleInvitedTab),
      (CommunityPeopleList.banned, _strings.communityBannedTab),
    ],
    chosen: _shown,
    onTap: (list) => setState(() => _shown = list),
  );

  Future<void> _refresh() async {
    unawaited(_community.reload());
    final worked = await _list(_shown).refresh();
    if (!worked && mounted) say(_strings.refreshFailed);
  }

  Widget _request(CommunityMember member) {
    final person = member.person;
    return PersonRow(
      key: ValueKey(person.userId),
      name: person.name,
      line: _when(member),
      photo: person.photo?.small,
      isLarge: true,
      onTap: _profileOf(person),
      onMore: () => openPersonMenu(person.name, person.userId),
      actions: [
        _button(person, _strings.plansAccept, _accept, kind: PillKind.primary),
        _button(person, _strings.communityNoThanks, _decline),
      ],
    );
  }

  Widget _member(CommunityMember member, CommunityDetails details) {
    final person = member.person;
    final username = person.username;
    return PersonRow(
      key: ValueKey(person.userId),
      name: person.isYou ? _strings.planHostYou : person.name,
      line: member.role != CommunityRole.member || username == null
          ? _strings.communityRole(member.role.name)
          : '@$username',
      photo: person.photo?.small,
      onTap: _profileOf(person),
      onMore: person.isYou ? null : () => _openMemberMenu(member, details),
    );
  }

  Widget _invited(CommunityMember member) => PersonRow(
    key: ValueKey(member.person.userId),
    name: member.person.name,
    line: _when(member),
    photo: member.person.photo?.small,
    onTap: _profileOf(member.person),
    actions: [_button(member.person, _strings.peopleTakeBack, _takeBack)],
  );

  Widget _banned(CommunityMember member) => PersonRow(
    key: ValueKey(member.person.userId),
    name: member.person.name,
    line: _when(member),
    photo: member.person.photo?.small,
  );

  Widget _button(
    PlanPerson person,
    String label,
    ValueChanged<PlanPerson> onTap, {
    PillKind kind = PillKind.quiet,
  }) => PillButton(
    label: label,
    kind: kind,
    semanticLabel: _strings.peopleAnswer(label, person.name),
    onTap: isBusy ? null : () => onTap(person),
  );

  String _when(CommunityMember member) => DiscoveryText(
    context,
    today: ref.watch(todayProvider),
  ).since(member.since, now: ref.watch(currentTimeProvider));
}
