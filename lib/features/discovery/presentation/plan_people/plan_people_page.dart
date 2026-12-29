import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_host.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_controllers.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/going_faces.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_layout.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// The people of an activity. Its host answers requests here, removes
/// somebody or takes an invitation back; members see who else is going.
class PlanPeoplePage extends ConsumerStatefulWidget {
  const PlanPeoplePage({
    required this.plan,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    this.first = MemberStatus.accepted,
    super.key,
  });

  /// An activity the person hosts or is in.
  final ItemRef plan;

  /// Which list the host sees first.
  final MemberStatus first;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PlanPeoplePage> createState() => _PlanPeoplePageState();
}

class _PlanPeoplePageState extends ConsumerState<PlanPeoplePage>
    with ActionRunner, PersonSafety {
  late MemberStatus _status = widget.first;

  String get _id => widget.plan.id;

  AppLocalizations get _strings => AppLocalizations.of(context);

  PlanMembersController _list(MemberStatus status) =>
      ref.read(planMembersProvider((activityId: _id, status: status)).notifier);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  /// Everything on this page, and the lists the plan is in.
  @override
  Future<void> reload() async {
    ref.invalidate(planMembersProvider);
    await ref.read(itemControllerProvider(widget.plan).notifier).reload();
  }

  @override
  void afterBlock(String userId) => unawaited(reload());

  /// Sends one answer about [person] and takes them off the list they were
  /// in. Returns whether it worked.
  Future<bool> _send(
    PlanPerson person,
    Future<void> Function(PlanHost host) send,
  ) async {
    final from = _status;
    final worked = await run(() => send(ref.read(planHostProvider)));
    if (!worked || !mounted) return false;
    _list(from).change(
      (members) => [
        for (final member in members)
          if (member.person.userId != person.userId) member,
      ],
    );
    ref.invalidate(
      planMembersProvider((activityId: _id, status: MemberStatus.accepted)),
    );
    await ref.read(itemControllerProvider(widget.plan).notifier).reload();
    return true;
  }

  Future<void> _accept(PlanPerson person) async {
    if (await _send(person, (host) => host.accept(_id, person.userId))) {
      unawaited(AppHaptics.success());
    }
  }

  Future<void> _ask(
    PlanPerson person, {
    required String title,
    required String message,
    required String action,
    required String back,
    required Future<void> Function(PlanHost host) send,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: action,
      cancelLabel: back,
      isDanger: true,
    );
    if (sure && mounted) await _send(person, send);
  }

  Future<void> _decline(PlanPerson person) => _ask(
    person,
    title: _strings.peopleDeclineTitle(person.name),
    message: _strings.peopleDeclineBody,
    action: _strings.peopleDecline,
    back: _strings.peopleGoBack,
    send: (host) => host.decline(_id, person.userId),
  );

  Future<void> _remove(PlanPerson person) => _ask(
    person,
    title: _strings.peopleRemoveTitle(person.name),
    message: _strings.peopleRemoveBody(person.name),
    action: _strings.peopleRemove,
    back: _strings.peopleKeep,
    send: (host) => host.remove(_id, person.userId),
  );

  Future<void> _takeBack(PlanPerson person) => _ask(
    person,
    title: _strings.peopleTakeBackTitle,
    message: _strings.peopleTakeBackBody(person.name),
    action: _strings.peopleTakeBack,
    back: _strings.peopleKeep,
    send: (host) => host.remove(_id, person.userId),
  );

  @override
  Widget build(BuildContext context) {
    final details = ref.watchPlan<ActivityDetails>(widget.plan);
    return details == null
        ? PlanPending(
            plan: widget.plan,
            onBack: widget.onBack,
            onSessionEnded: widget.onSessionEnded,
          )
        : _people(details);
  }

  Widget _people(ActivityDetails details) {
    final item = details.item;
    final hasStarted = ref.watch(
      currentTimeProvider.select((now) => !item.startsAt.isAfter(now)),
    );
    // Who asked or was invited says nothing any more once it started.
    final canChange =
        details.isOwn && details.status == PlanStatus.published && !hasStarted;
    final status = canChange ? _status : MemberStatus.accepted;
    final provider = planMembersProvider((activityId: _id, status: status));
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final isFull = item.seatsLeft == 0;
    final list = ref.watch(provider);
    final hasRequests =
        status == MemberStatus.pending &&
        (list.value?.items.isNotEmpty ?? false);
    return PeopleLayout<PlanMember>(
      bar: PageBar(title: item.title, onBack: widget.onBack, onPanel: true),
      headline: details.status == PlanStatus.cancelled
          ? _strings.offerCancelled
          : _strings.peopleSeatsLeft(item.seatsLeft),
      line: _strings.peopleGoing(item.going, item.capacity),
      faces: GoingFaces(activityId: _id),
      chips: canChange ? _chips(details) : null,
      list: list,
      lead: hasRequests && isFull ? const _FullNote() : null,
      empty: switch (status) {
        MemberStatus.pending => PeopleMessage(
          title: _strings.peopleNoRequests,
          message: _strings.peopleNoRequestsBody,
        ),
        MemberStatus.invited => PeopleMessage(
          title: _strings.peopleNobodyInvited,
          message: _strings.peopleNobodyInvitedBody,
        ),
        // The host is always in it.
        MemberStatus.accepted => null,
      },
      itemBuilder: (context, member, _) => switch (status) {
        MemberStatus.pending => _request(member, isFull: isFull),
        MemberStatus.accepted => _going(member, details, canRemove: canChange),
        MemberStatus.invited => _invited(member),
      },
      button: canChange && !hasRequests
          ? (
              label: _strings.planInvite,
              onTap: () => widget.onOpen(
                PlanPartDestination(widget.plan, PlanPart.invite),
              ),
            )
          : null,
      onRefresh: _refresh,
      onLoadMore: ({again = false}) => _list(status).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _chips(ActivityDetails details) => ChoiceChips<MemberStatus>(
    label: _strings.peopleWhich,
    options: [
      (MemberStatus.pending, _strings.peopleRequests(details.waiting)),
      (MemberStatus.accepted, _strings.peopleGoingTab),
      (MemberStatus.invited, _strings.peopleInvitedTab),
    ],
    chosen: _status,
    onTap: (status) => setState(() => _status = status),
  );

  Future<void> _refresh() async {
    unawaited(ref.read(itemControllerProvider(widget.plan).notifier).reload());
    final worked = await _list(_status).refresh();
    if (!worked && mounted) say(_strings.refreshFailed);
  }

  Widget _request(PlanMember member, {required bool isFull}) {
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
        _button(
          person,
          _strings.plansAccept,
          isFull ? null : _accept,
          kind: PillKind.primary,
        ),
        _button(person, _strings.peopleDecline, _decline),
      ],
    );
  }

  Widget _going(
    PlanMember member,
    ActivityDetails details, {
    required bool canRemove,
  }) {
    final person = member.person;
    final isHost = person.userId == details.hostId;
    final username = person.username;
    return PersonRow(
      key: ValueKey(person.userId),
      name: person.isYou ? _strings.planHostYou : person.name,
      line: isHost
          ? _strings.peopleHost
          : person.isYou || username == null
          ? _strings.peopleGoingTab
          : '@$username',
      photo: person.photo?.small,
      onTap: _profileOf(person),
      actions: [
        if (canRemove && !isHost)
          _button(person, _strings.peopleRemove, _remove),
      ],
      onMore: details.isOwn || person.isYou
          ? null
          : () => openPersonMenu(person.name, person.userId),
    );
  }

  Widget _invited(PlanMember member) => PersonRow(
    key: ValueKey(member.person.userId),
    name: member.person.name,
    line: _when(member),
    photo: member.person.photo?.small,
    onTap: _profileOf(member.person),
    actions: [_button(member.person, _strings.peopleTakeBack, _takeBack)],
  );

  Widget _button(
    PlanPerson person,
    String label,
    ValueChanged<PlanPerson>? onTap, {
    PillKind kind = PillKind.quiet,
  }) => PillButton(
    label: label,
    kind: kind,
    semanticLabel: _strings.peopleAnswer(label, person.name),
    onTap: isBusy || onTap == null ? null : () => onTap(person),
  );

  String _when(PlanMember member) => DiscoveryText(
    context,
    today: ref.watch(todayProvider),
  ).since(member.since, now: ref.watch(currentTimeProvider));

  /// Without a username they do not appear in People, so there is no
  /// profile to open.
  VoidCallback? _profileOf(PlanPerson person) =>
      person.isYou || person.username == null
      ? null
      : () => widget.onOpen(
          RefDestination(ItemRef(ItemType.person, person.userId)),
        );
}

/// Why nobody can be accepted right now.
class _FullNote extends StatelessWidget {
  const _FullNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.large),
    child: Text(
      AppLocalizations.of(context).peopleFull,
      style: AppTypography.callout.style(
        Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}
