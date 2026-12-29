import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_controllers.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_layout.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';

/// Everybody the person is connected with, to invite them to an activity.
/// The page around it says what stands above them.
class InvitePeople extends ConsumerStatefulWidget {
  const InvitePeople({
    required this.plan,
    required this.bar,
    required this.headline,
    required this.line,
    required this.onOpen,
    required this.onSessionEnded,
    this.faces,
    this.button,
    super.key,
  });

  /// The person's own activity, which is on.
  final ItemRef plan;
  final Widget bar;
  final String headline;
  final String line;
  final Widget? faces;

  /// A step that matters more here than inviting.
  final ({String label, VoidCallback onTap})? button;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<InvitePeople> createState() => _InvitePeopleState();
}

class _InvitePeopleState extends ConsumerState<InvitePeople> with ActionRunner {
  String get _id => widget.plan.id;

  PlanStandingsController get _standings =>
      ref.read(planStandingsProvider(_id).notifier);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() async {
    ref
      ..invalidate(planStandingsProvider(_id))
      ..invalidate(planMembersProvider);
    await ref.read(itemControllerProvider(widget.plan).notifier).reload();
  }

  Future<void> _invite(PlanPerson person) async {
    var status = MemberStatus.invited;
    final worked = await run(() async {
      try {
        await ref.read(planHostProvider).invite(_id, person.userId);
      } on AppException catch (error) {
        // Something happened meanwhile, and the row can say what.
        status = switch (error.code) {
          'already_invited' => MemberStatus.invited,
          'already_member' => MemberStatus.accepted,
          'request_already_waiting' => MemberStatus.pending,
          _ => throw error,
        };
      }
    });
    if (worked) _show(person, status);
  }

  Future<void> _accept(PlanPerson person) async {
    final worked = await run(
      () => ref.read(planHostProvider).accept(_id, person.userId),
    );
    if (worked) _show(person, MemberStatus.accepted);
  }

  void _show(PlanPerson person, MemberStatus status) {
    unawaited(AppHaptics.success());
    _standings.put(person.userId, status);
    ref.invalidate(planMembersProvider);
    unawaited(ref.read(itemControllerProvider(widget.plan).notifier).reload());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(connectionsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final standings = ref.watch(planStandingsProvider(_id));
    final list = ref.watch(connectionsProvider);
    // An invitation can still go out then, for when somebody leaves.
    final isFull = ref.watch(
      itemControllerProvider(widget.plan).select(
        (state) => switch (state.value?.details) {
          ActivityDetails(:final item) => item.seatsLeft == 0,
          _ => false,
        },
      ),
    );
    return PeopleLayout<PlanPerson>(
      bar: widget.bar,
      headline: widget.headline,
      line: widget.line,
      faces: widget.faces,
      // Until both are there, a button could offer the wrong thing.
      list: standings.isLoading && !standings.hasValue
          ? const AsyncLoading()
          : list,
      empty: PeopleMessage(
        title: strings.inviteNobody,
        message: strings.inviteNobodyBody,
      ),
      itemBuilder: (context, person, _) => _row(
        person,
        standings.value?[person.userId],
        strings,
        isFull: isFull,
      ),
      button: widget.button,
      onRefresh: () async {
        ref.invalidate(planStandingsProvider(_id));
        final worked = await ref.read(connectionsProvider.notifier).refresh();
        if (!worked && mounted) say(strings.refreshFailed);
      },
      onLoadMore: ({again = false}) =>
          ref.read(connectionsProvider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _row(
    PlanPerson person,
    MemberStatus? status,
    AppLocalizations strings, {
    required bool isFull,
  }) {
    final username = person.username;
    final hasAsked = status == MemberStatus.pending;
    Widget button(String label, VoidCallback? onTap) => PillButton(
      label: label,
      kind: widget.button == null ? PillKind.primary : PillKind.quiet,
      semanticLabel: strings.peopleAnswer(label, person.name),
      onTap: isBusy ? null : onTap,
    );
    return PersonRow(
      key: ValueKey(person.userId),
      name: person.name,
      line: hasAsked
          ? strings.inviteAsked
          : username == null
          ? ''
          : '@$username',
      photo: person.photo?.small,
      onTap: username == null
          ? null
          : () => widget.onOpen(
              RefDestination(ItemRef(ItemType.person, person.userId)),
            ),
      actions: [
        switch (status) {
          null => button(strings.planInvite, () => _invite(person)),
          MemberStatus.pending => button(
            strings.plansAccept,
            isFull ? null : () => _accept(person),
          ),
          MemberStatus.invited => _Standing(strings.inviteDone),
          MemberStatus.accepted => _Standing(strings.peopleGoingTab),
        },
      ],
    );
  }
}

/// How somebody stands, in the place of a button.
class _Standing extends StatelessWidget {
  const _Standing(this.word);

  final String word;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      word,
      style: AppTypography.subheadline
          .withWeight(FontWeight.w600)
          .style(AppPanelColors.of(context).secondary),
    ),
  );
}
