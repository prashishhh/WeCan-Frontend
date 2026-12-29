import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/met_plans.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/requests_controller.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/free_person_entry.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/met_question.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/more_time_sheet.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/nobody_free.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_dock.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// WE CAN NOW: everybody who is free and wants this person to know, and the
/// person's own time in a bar at the lower edge. It says no distance and no
/// number of people.
class NowPage extends ConsumerStatefulWidget {
  const NowPage({
    required this.onOpenPerson,
    required this.onOpenItem,
    required this.onOpenRequests,
    required this.onStart,
    required this.onOpenChat,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<FreePerson> onOpenPerson;

  /// Opens one of today's activities, offered while nobody is free.
  final ValueChanged<DiscoveryItem> onOpenItem;
  final VoidCallback onOpenRequests;
  final VoidCallback onStart;

  /// Called with the id of the chat.
  final ValueChanged<String> onOpenChat;
  final VoidCallback onClose;

  /// Called when taking part needs a finished profile first.
  final VoidCallback onFinishProfile;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<NowPage> createState() => _NowPageState();
}

class _NowPageState extends ConsumerState<NowPage>
    with ActionRunner, PersonSafety, NowSafety {
  /// The server does not say when somebody becomes free.
  static const _refreshEvery = Duration(minutes: 1);

  late final Timer _refresh;
  late final AppLifecycleListener _lifecycle;

  NowController get _controller => ref.read(nowControllerProvider.notifier);
  FreePeopleController get _people =>
      ref.read(freePeopleControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(_refreshEvery, (_) => _refreshPeople());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(_controller.reload());
        _refreshPeople();
      },
    );
  }

  @override
  void dispose() {
    _refresh.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Only while somebody is looking at the page.
  void _refreshPeople() {
    final state = WidgetsBinding.instance.lifecycleState;
    final isInFront = state == null || state == AppLifecycleState.resumed;
    if (isInFront && (ModalRoute.of(context)?.isCurrent ?? true)) {
      unawaited(_people.refreshQuietly());
    }
  }

  /// The page itself stays after a block.
  @override
  void close() {}

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() =>
      Future.wait([_controller.reload(), _people.refresh()]);

  Future<void> _end(NowSession session) async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.nowEndTitle,
      message: strings.nowEndBody,
      confirmLabel: strings.nowEnd,
      cancelLabel: strings.notNow,
    );
    if (sure && mounted) await run(() => _controller.end(session));
  }

  Future<void> _addTime(NowSession session, DiscoveryText text) async {
    final minutes = await showMoreTimeSheet(
      context,
      details: session.details,
      now: ref.read(currentTimeProvider),
      text: text,
    );
    if (minutes == null || !mounted) return;
    await run(() => _controller.extend(session.id, minutes: minutes));
  }

  Future<void> _helpAfter(MetPlan plan) async {
    final person = plan.person;
    final choice = await showMetHelp(context, name: person.name);
    if (!mounted) return;
    switch (choice) {
      case SafetyChoice.report:
        await reportNow(
          NowReportTarget(NowReportKind.invitation, plan.invitationId),
        );
      case SafetyChoice.block:
        await blockPerson(person.name, person.userId);
      case null:
        ref.read(metPlansProvider.notifier).forget(person.userId);
    }
  }

  void _listenForSignOut(AsyncValue<Object?>? _, AsyncValue<Object?> next) {
    if (next.error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(nowControllerProvider, _listenForSignOut)
      ..listen(freePeopleControllerProvider, _listenForSignOut)
      // Keeps track of who said yes to the person, see `MetPlans`.
      ..watch(requestsProvider(NowDirection.sent).select((_) => null));
    final now = ref.watch(currentTimeProvider);
    final met = ref
        .watch(metPlansProvider)
        .where((plan) => !plan.isOpenAt(now))
        .firstOrNull;
    if (met != null) {
      return MetQuestion(
        person: met.person,
        onYes: () =>
            ref.read(metPlansProvider.notifier).forget(met.person.userId),
        onNo: () => _helpAfter(met),
      );
    }
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final strings = text.strings;
    final own = ref.watch(nowControllerProvider);
    final data = own.value;
    final people = ref.watch(freePeopleControllerProvider);
    final loaded = people.value;
    final session = data?.own.session;
    final open = session != null && session.isOpenAt(now) ? session : null;
    final isEmpty =
        loaded != null &&
        loaded.nextCursor == null &&
        !loaded.items.any((one) => one.isOpenAt(now));
    final area = data?.own.area;
    final waiting = open?.waitingInvitations ?? 0;
    return PagedListPage(
      header: PageBar(
        title: area == null ? strings.nowName : strings.nowInArea(area.name),
        onBack: widget.onClose,
        action: PillButton(
          label: waiting > 0
              ? strings.nowWaiting(waiting)
              : strings.nowRequests,
          kind: waiting > 0 ? PillKind.primary : PillKind.quiet,
          onTap: widget.onOpenRequests,
        ),
      ),
      emptyText: null,
      lead: isEmpty
          ? NobodyFree(
              isFree: open != null,
              area: area,
              text: text,
              onOpenItem: widget.onOpenItem,
            )
          : null,
      // Whoever's time ran out leaves the list without a new request.
      arrange: (people) => [
        for (final free in people)
          if (free.isOpenAt(now)) free,
      ],
      list: people,
      problem: (error) => NowProblem(
        error: error,
        onRetry: reload,
        onFinishProfile: widget.onFinishProfile,
      ),
      itemBuilder: (context, free, _) => FreePersonEntry(
        key: ValueKey(free.sessionId),
        free: free,
        now: now,
        text: text,
        onOpen: () => widget.onOpenPerson(free),
      ),
      bottomBar: data == null || loaded == null
          ? null
          : _dock(data, open, now, text),
      onBack: widget.onClose,
      onRefresh: reload,
      onLoadMore: _people.loadMore,
      onFinishProfile: widget.onFinishProfile,
    );
  }

  Widget _dock(
    NowData data,
    NowSession? session,
    DateTime now,
    DiscoveryText text,
  ) {
    VoidCallback? change(Future<void> Function(NowSession session) send) =>
        session == null || isBusy ? null : () => unawaited(send(session));
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: AppSpacing.smallMedium),
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.smallMedium),
        child: NowDock(
          session: session,
          cancelledWith: data.cancelledWith,
          ownPhoto: ref.watch(
            homeControllerProvider.select((home) => home.value?.ownPhoto),
          ),
          now: now,
          text: text,
          onStart: widget.onStart,
          onPause: change((one) => run(() => _controller.pause(one.id))),
          onResume: change((one) => run(() => _controller.resume(one.id))),
          onMoreTime: change((one) => _addTime(one, text)),
          onEnd: change(_end),
          onOpenChat: (match) => widget.onOpenChat(match.conversationId),
        ),
      ),
    );
  }
}
