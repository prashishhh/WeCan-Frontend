import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/navigation/title_tabs.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_controller.dart';
import 'package:we_can/features/discovery/presentation/plans/widgets/answer_entry.dart';
import 'package:we_can/features/discovery/presentation/plans/widgets/next_plan_panel.dart';
import 'package:we_can/features/discovery/presentation/plans/widgets/plan_entry.dart';

/// The person's own activities and events, coming and past.
///
/// What waits for their answer leads, then what comes next, then the rest
/// by day. Nothing shows twice.
class PlansPage extends ConsumerStatefulWidget {
  const PlansPage({
    required this.onOpen,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends ConsumerState<PlansPage> with ActionRunner {
  var _type = PlanType.activity;
  var _period = PlanPeriod.current;

  static const _soughtAlignment = 0.3;

  final _scroll = ScrollController();

  /// Stands on the plan that is being looked for.
  final _soughtKey = GlobalKey();
  String? _sought;

  /// Kinds whose list answered that they are switched off.
  final _switchedOff = <PlanType>{};

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Turns to the list of [plan], and then to the plan once it is there.
  void _show(ItemRef plan) {
    setState(() {
      _type = PlanType.of(plan.type)!;
      _period = PlanPeriod.current;
      _sought = plan.id;
    });
    ref.read(planToShowProvider.notifier).done();
  }

  void _seekSoon({bool goesUp = false}) => WidgetsBinding.instance
      .addPostFrameCallback((_) => _seek(goesUp: goesUp));

  /// Rows are built only near the screen, and drafts come last. So the
  /// search starts at the end and goes up one screen with each frame.
  void _seek({required bool goesUp}) {
    if (!mounted || _sought == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    if (!position.hasContentDimensions) return;
    if (_soughtKey.currentContext case final row?) {
      _sought = null;
      Scrollable.ensureVisible(row, alignment: _soughtAlignment);
      return;
    }
    if (goesUp && position.pixels <= position.minScrollExtent) {
      _sought = null;
      return;
    }
    position.jumpTo(
      goesUp
          ? math.max(
              position.minScrollExtent,
              position.pixels - position.viewportDimension,
            )
          : position.maxScrollExtent,
    );
    _seekSoon(goesUp: true);
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() async => ref
    ..invalidate(plansProvider)
    ..invalidate(plansToAnswerProvider)
    ..invalidate(homeControllerProvider);

  /// The kinds that are switched on. The home page knows beforehand; the
  /// list itself has the last word.
  List<PlanType> _types() {
    final (hasActivities, hasEvents) = ref.watch(
      homeControllerProvider.select((state) {
        final home = state.value?.home;
        return (
          home == null || home.activities != null,
          home == null || home.events != null,
        );
      }),
    );
    final types = [
      if (hasActivities && !_switchedOff.contains(PlanType.activity))
        PlanType.activity,
      if (hasEvents && !_switchedOff.contains(PlanType.event)) PlanType.event,
    ];
    return types.isEmpty ? [_type] : types;
  }

  void _listen(PlansQuery query) => ref.listen(plansProvider(query), (_, next) {
    if (next.error case AppException(:final failure)) {
      if (failure == AppFailure.unauthorized && query.type == _type) {
        widget.onSessionEnded();
      }
      if (failure == AppFailure.notFound && _switchedOff.isEmpty) {
        setState(() => _switchedOff.add(query.type));
      }
    }
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final types = _types();
    final type = types.contains(_type) ? _type : types.first;
    final query = (type: type, period: _period);
    _listen(query);
    final plans = ref.watch(plansProvider(query));
    // The other kinds load behind this one, so switching shows them at once.
    if (plans.hasValue) {
      for (final other in types.where((other) => other != type)) {
        final behind = (type: other, period: _period);
        _listen(behind);
        ref.watch(plansProvider(behind));
      }
    }
    ref.listen(planToShowProvider, (_, plan) {
      if (plan != null) _show(plan);
    });
    if (_sought != null &&
        !plans.isLoading &&
        (plans.value?.items.any((plan) => plan.id == _sought) ?? false)) {
      _seekSoon();
    }
    // Only activities are answered. A failure leaves this part out; what
    // it holds then stands in the list like every other plan.
    final answers = type == PlanType.activity && _period == PlanPeriod.current
        ? ref.watch(plansToAnswerProvider)
        : null;
    final toAnswer = answers?.value;
    final waiting = toAnswer?.items ?? const <OwnPlan>[];
    final waitingIds = {for (final plan in waiting) plan.id};
    final now = ref.watch(currentTimeProvider);
    final next = _period == PlanPeriod.past
        ? null
        : OwnPlan.upcoming(
            (plans.value?.items ?? const <OwnPlan>[]).where(
              (plan) => !waitingIds.contains(plan.id),
            ),
            now: now,
            limit: 1,
          ).firstOrNull;
    final hasNothing =
        plans.value?.items.isEmpty == true &&
        plans.value?.nextCursor == null &&
        waiting.isEmpty;
    final isNew = hasNothing && _period == PlanPeriod.current;
    return PagedListPage<OwnPlan>(
      scrollController: _scroll,
      shows: query,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenEdge,
          AppSpacing.small,
          AppSpacing.screenEdge,
          0,
        ),
        child: TitleTabs<PlanType>(
          tabs: [
            for (final one in types)
              (
                one,
                one == PlanType.activity
                    ? strings.sectionActivities
                    : strings.sectionEvents,
              ),
          ],
          chosen: type,
          onTap: _switchTo,
        ),
      ),
      filters: _periods(strings, canMake: !isNew),
      emptyText: hasNothing && !isNew ? strings.plansNonePast : null,
      lead: isNew ? _nothing(strings, type) : _lead(toAnswer, next, text),
      // The list waits for them, or it would jump when they arrive.
      list: answers != null && answers.isLoading && !answers.hasValue
          ? const AsyncLoading()
          : plans,
      arrange: (plans) {
        final rest = [
          for (final plan in plans)
            if (plan.id != next?.id && !waitingIds.contains(plan.id)) plan,
        ];
        // Drafts are nobody's plan yet, so they come after everything.
        return [
          for (final plan in rest)
            if (plan.status != PlanStatus.draft) plan,
          for (final plan in rest)
            if (plan.status == PlanStatus.draft) plan,
        ];
      },
      itemBuilder: (context, plan, before) => PlanEntry(
        key: plan.id == _sought ? _soughtKey : ValueKey(plan.id),
        plan: plan,
        before: before,
        period: _period,
        text: text,
        onTap: () => widget.onOpen(PlanDestination(plan)),
        onOpenChat: _chatOf(plan),
      ),
      onBack: null,
      onRefresh: () => _refresh(query),
      onLoadMore: ({again = false}) =>
          ref.read(plansProvider(query).notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _periods(AppLocalizations strings, {required bool canMake}) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenEdge,
      0,
      AppSpacing.screenEdge,
      AppSpacing.small,
    ),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          ChoiceChips<PlanPeriod>(
            label: strings.plansPeriod,
            options: [
              (PlanPeriod.current, strings.plansUpcoming),
              (PlanPeriod.past, strings.plansPast),
            ],
            chosen: _period,
            inset: 0,
            onTap: (period) => setState(() => _period = period),
          ),
          if (canMake) PillButton(label: strings.plansMake, onTap: _makePlan),
        ],
      ),
    ),
  );

  void _switchTo(PlanType type) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    // One that failed behind the other list gets another try.
    final list = plansProvider((type: type, period: _period));
    if (ref.read(list).hasError) ref.invalidate(list);
    setState(() => _type = type);
  }

  void _makePlan() => widget.onOpen(const MakePlanDestination());

  Widget _nothing(AppLocalizations strings, PlanType type) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.extraLarge),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageMessage(
          title: strings.plansNone,
          message: strings.plansNoneBody,
          actionLabel: strings.plansMake,
          onAction: _makePlan,
        ),
        WeCanButton(
          label: strings.plansLookAround,
          kind: WeCanButtonKind.text,
          onPressed: () => widget.onOpen(
            SectionDestination(switch (type) {
              PlanType.activity => HomeSection.activities,
              PlanType.event => HomeSection.events,
            }),
          ),
        ),
      ],
    ),
  );

  /// What waits for an answer, and what comes next.
  Widget? _lead(
    PagedItems<OwnPlan>? toAnswer,
    OwnPlan? next,
    DiscoveryText text,
  ) {
    final waiting = toAnswer?.items ?? const <OwnPlan>[];
    if (waiting.isEmpty && next == null) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final plan in waiting)
          AnswerEntry(
            key: ValueKey(plan.id),
            plan: plan,
            text: text,
            onTap: () => widget.onOpen(PlanDestination(plan)),
            onAccept: isBusy ? null : () => _answer(plan, accept: true),
            onRefuse: isBusy ? null : () => _answer(plan, accept: false),
            onSeeRequests: () =>
                widget.onOpen(PlanPartDestination(plan.ref, PlanPart.requests)),
          ),
        if (toAnswer?.nextCursor != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.large),
            child: WeCanButton(
              label: text.strings.plansMoreToAnswer,
              kind: WeCanButtonKind.text,
              onPressed: () => ref
                  .read(plansToAnswerProvider.notifier)
                  .loadMore(again: true),
            ),
          ),
        if (next != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.extraLarge),
            child: NextPlanPanel(
              plan: next,
              text: text,
              onTap: () => widget.onOpen(PlanDestination(next)),
              onOpenChat: _chatOf(next),
            ),
          ),
      ],
    );
  }

  VoidCallback? _chatOf(OwnPlan plan) => switch (plan.conversationId) {
    final id? => () => widget.onOpen(ChatDestination(id)),
    null => null,
  };

  /// Accepting an invitation is joining, and refusing one is leaving.
  Future<void> _answer(OwnPlan plan, {required bool accept}) async {
    final item = ItemRef(ItemType.activity, plan.id);
    final ItemRepository items = ref.read(itemRepositoryProvider);
    final worked = await run(
      () => accept ? items.join(item) : items.leave(item),
    );
    if (!worked) return;
    if (accept) unawaited(AppHaptics.success());
    await reload();
  }

  Future<void> _refresh(PlansQuery query) async {
    final hadList = ref.read(plansProvider(query)).hasValue;
    ref.invalidate(plansToAnswerProvider);
    final worked = await ref.read(plansProvider(query).notifier).refresh();
    // Without a list the page itself says what went wrong.
    if (worked || !hadList || !mounted) return;
    say(AppLocalizations.of(context).refreshFailed);
  }
}
