import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_providers.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/kind_step.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_done.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_preview.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/what_step.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/when_step.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/where_step.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/who_step.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_controller.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';

/// Makes a small activity or an event: which one, four short questions, and
/// a look at what others will see.
///
/// Nothing is sent before the last page. Until then the answers stay on the
/// phone, also when the app closes. A [draft] that is being changed is kept
/// by the backend already, so leaving asks first instead.
class MakePlanPage extends ConsumerStatefulWidget {
  const MakePlanPage({
    required this.onClose,
    required this.onOpenPlan,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.draft,
    super.key,
  });

  final VoidCallback onClose;

  /// The person's own draft to change. Null makes a new plan.
  final ItemRef? draft;

  /// Opens the page of the new plan in place of this one.
  final ValueChanged<ItemRef> onOpenPlan;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<MakePlanPage> createState() => _MakePlanPageState();
}

enum _Stage { kind, questions, preview, done }

class _MakePlanPageState extends ConsumerState<MakePlanPage> with ActionRunner {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _place = TextEditingController();
  final _link = TextEditingController();
  final _cost = TextEditingController();
  late final AppLifecycleListener _lifecycle;

  var _stage = _Stage.kind;
  var _step = PlanStep.what;

  /// Null until a kind is chosen.
  PlanForm? _form;

  /// Kept from an earlier visit, until it is taken up or replaced.
  PlanForm? _unfinished;
  PlanRefusal? _refusal;

  /// How the plan stands once it was published.
  PlanStatus? _status;

  static const _firstHour = 17;
  static const _length = Duration(hours: 2);
  static const _activityPeople = 6;
  static const _eventSeats = 40;
  static const _checkTakes = Duration(hours: 24);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _keep);
    if (widget.draft case final draft?) {
      ref.listenManual(planAnswersProvider(draft), (_, next) {
        if (next.value case final form? when _form == null) _take(form);
        _endWhenAsked(next);
      });
    } else {
      unawaited(_readUnfinished());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    for (final text in [_title, _description, _place, _link, _cost]) {
      text.dispose();
    }
    super.dispose();
  }

  void _endWhenAsked(AsyncValue<Object?> state) {
    if (state.error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async => ref.invalidate(planAllowancesProvider);

  Future<void> _readUnfinished() async {
    final form = await ref.read(planFormStoreProvider)?.read();
    if (mounted && form != null) setState(() => _unfinished = form);
  }

  /// Writes the answers to the phone.
  void _keep() {
    final form = _form;
    if (widget.draft != null || form == null || form.isEmpty) return;
    if (_stage == _Stage.done) return;
    unawaited(ref.read(planFormStoreProvider)?.save(form));
  }

  void _forget() => unawaited(switch (widget.draft) {
    final draft? => ref.read(keptPlanProvider).forget(draft.id),
    null => ref.read(planFormStoreProvider)?.clear(),
  });

  void _begin(PlanType type) {
    final tomorrow = ref.read(todayProvider).add(const Duration(days: 1));
    final startsAt = NepalTime.at(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      _firstHour,
    );
    _take(
      PlanForm(
        type: type,
        clientId: newIdempotencyKey(),
        startsAt: startsAt,
        endsAt: startsAt.add(_length),
        capacity: switch (type) {
          PlanType.activity => _activityPeople,
          PlanType.event => _eventSeats,
        },
      ),
    );
  }

  void _take(PlanForm form) {
    _title.text = form.title;
    _description.text = form.description;
    _place.text = form.placeText;
    _link.text = form.onlineLink;
    _cost.text = form.costNote;
    setState(() {
      _form = form;
      _refusal = null;
      _stage = _Stage.questions;
      _step = PlanStep.what;
    });
  }

  void _change(PlanForm form) => setState(() {
    _form = form;
    _refusal = null;
  });

  void _goTo(_Stage stage, [PlanStep step = PlanStep.who]) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _stage = stage;
      _step = step;
    });
    _keep();
  }

  Future<void> _close() async {
    if (widget.draft != null && _form!.isChanged) {
      final strings = AppLocalizations.of(context);
      final sure = await showConfirmSheet(
        context,
        title: strings.makePlanLeaveTitle,
        message: strings.makePlanLeaveBody,
        confirmLabel: strings.makePlanLeave,
        cancelLabel: strings.makePlanStay,
      );
      if (!sure || !mounted) return;
    }
    _keep();
    widget.onClose();
  }

  void _back() {
    if (isBusy) return;
    switch (_stage) {
      case _Stage.kind || _Stage.done:
        widget.onClose();
      case _Stage.preview:
        _goTo(_Stage.questions);
      case _Stage.questions when _step == PlanStep.what:
        unawaited(_close());
      case _Stage.questions:
        _goTo(_Stage.questions, PlanStep.values[_step.index - 1]);
    }
  }

  void _next() => _step == PlanStep.who
      ? _goTo(_Stage.preview)
      : _goTo(_Stage.questions, PlanStep.values[_step.index + 1]);

  Future<void> _chooseArea() async {
    final choice = await showAreaPicker(context, isAway: false);
    final area = choice?.area;
    if (area == null || !mounted) return;
    // A listed place belongs to its area.
    final isListed = _form!.place != null;
    if (isListed) _place.clear();
    _change(
      _form!.copyWith(
        area: area,
        place: (value: null),
        placeText: isListed ? '' : null,
      ),
    );
  }

  /// Saves the plan as a draft, and then lets others see it if [publish].
  /// When only the second part fails, the next try goes on from the draft.
  Future<void> _send({required bool publish}) async {
    final maker = ref.read(planMakerProvider);
    PlanStatus? status;
    AppException? refused;
    final worked = await run(() async {
      try {
        final saved = await savePlan(maker, _form!, onSending: _remember);
        _remember(saved);
        if (publish) status = await maker.publish(saved.type, saved.savedId!);
      } on AppException catch (error) {
        if (!_canExplain(error)) rethrow;
        refused = error;
      }
    });
    if (!mounted) return;
    if (refused case final error?) return _explainRefusal(error);
    if (!worked) return;
    _forget();
    ref
      ..invalidate(plansProvider)
      ..invalidate(homeControllerProvider);
    if (widget.draft case final draft?) {
      ref.invalidate(itemControllerProvider(draft));
    } else if (!publish) {
      final saved = _form!;
      ref
          .read(planToShowProvider.notifier)
          .show(ItemRef(saved.type.itemType, saved.savedId!));
    }
    if (!publish) {
      say(AppLocalizations.of(context).makePlanSaved);
      widget.onClose();
      return;
    }
    unawaited(AppHaptics.success());
    setState(() {
      _status = status;
      _stage = _Stage.done;
    });
  }

  /// Keeps what is known about the draft, also when the page is gone before
  /// an answer arrives.
  void _remember(PlanForm form) {
    _form = form;
    if (mounted) _keep();
  }

  bool _canExplain(AppException error) {
    if (!mounted) return false;
    final strings = AppLocalizations.of(context);
    return planRefusal(error, strings) != null ||
        planFailureText(error, strings) != null;
  }

  void _explainRefusal(AppException error) {
    final strings = AppLocalizations.of(context);
    final refusal = planRefusal(error, strings);
    if (refusal == null) return say(planFailureText(error, strings)!);
    unawaited(AppHaptics.warning());
    // What is gone cannot stay chosen.
    _form = switch (error.code) {
      'place_not_listed' => _form!.copyWith(place: (value: null)),
      'not_in_community' => _form!.copyWith(community: (value: null)),
      _ => _form,
    };
    _goTo(_Stage.questions, refusal.step);
    setState(() => _refusal = refusal);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(planAllowancesProvider, (_, next) => _endWhenAsked(next));
    final allowances = ref.watch(planAllowancesProvider);
    return PopScope(
      canPop: _stage == _Stage.kind || _stage == _Stage.done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.normal,
        child: KeyedSubtree(
          key: ValueKey((_stage, _step)),
          child: switch (_stage) {
            _Stage.kind => switch (widget.draft) {
              final draft? => _waiting(
                ref.watch(planAnswersProvider(draft)),
                onRetry: () => ref.invalidate(planAnswersProvider(draft)),
              ),
              null => _kind(allowances),
            },
            _Stage.questions => _question(_form!, allowances.value),
            _Stage.preview => _preview(_form!),
            _Stage.done => _done(_form!, _status!),
          },
        ),
      ),
    );
  }

  DiscoveryText _text() =>
      DiscoveryText(context, today: ref.watch(todayProvider));

  Widget _kind(AsyncValue<PlanAllowances> allowances) {
    final known = allowances.value;
    if (known == null) {
      return _waiting(
        allowances,
        onRetry: () => ref.invalidate(planAllowancesProvider),
      );
    }
    return KindStep(
      allowances: known,
      unfinished: switch (_unfinished) {
        final form? when form.title.trim().isNotEmpty => form.title.trim(),
        final _? => AppLocalizations.of(context).makePlanTitle,
        null => null,
      },
      text: _text(),
      onKind: _begin,
      onCarryOn: () => _take(_unfinished!),
      onClose: widget.onClose,
    );
  }

  Widget _question(PlanForm form, PlanAllowances? allowances) {
    // Without another choice a plan is where the person is looking.
    final home = ref.watch(
      homeControllerProvider.select((state) => state.value?.home.area),
    );
    if (form.area == null && home != null) {
      form = _form = form.copyWith(area: home);
    }
    final strings = AppLocalizations.of(context);
    final categories = ref.watch(planCategoriesProvider);
    final now = ref.watch(currentTimeProvider);
    final time = form.timeProblem(now);
    final text = _text();
    final refusal = _refusal?.step == _step ? _refusal : null;
    final isReady = switch (_step) {
      PlanStep.what => form.hasWords,
      PlanStep.when => time == null || time == PlanTimeProblem.registrationEnds,
      PlanStep.where => form.hasWhere,
      // Time went by, or an earlier answer was changed since.
      PlanStep.who =>
        form.hasWho && form.hasWords && form.hasWhere && time == null,
    };
    final canDecideLater =
        _step == PlanStep.where &&
        form.type == PlanType.activity &&
        form.placeText.trim().isNotEmpty;
    return QuestionLayout(
      isFirst: _step == PlanStep.what,
      title: strings.makePlanStep(form.type.name, _step.index + 1),
      onBack: _back,
      nextLabel: _step == PlanStep.who
          ? strings.makePlanSee
          : _step == PlanStep.where &&
                form.type == PlanType.activity &&
                form.placeText.trim().isEmpty
          ? strings.makePlanPlaceLater
          : null,
      onNext: isReady ? _next : null,
      second: canDecideLater
          ? (
              label: strings.makePlanPlaceLater,
              onTap: () {
                _place.clear();
                _change(form.copyWith(placeText: '', place: (value: null)));
                _next();
              },
            )
          : null,
      children: [
        switch (_step) {
          PlanStep.what => WhatStep(
            form: form,
            title: _title,
            description: _description,
            categories: categories.value ?? const <Choice>[],
            onRetryCategories: categories.hasError && !categories.isLoading
                ? () => ref.invalidate(planCategoriesProvider)
                : null,
            refusal: refusal,
            onChanged: _change,
          ),
          PlanStep.when => WhenStep(
            form: form,
            now: now,
            needsCheck:
                form.type == PlanType.event &&
                (allowances?.events?.needsCheck ?? false),
            text: text,
            onChanged: _change,
          ),
          PlanStep.where => WhereStep(
            form: form,
            place: _place,
            link: _link,
            refusal: refusal,
            text: text,
            onChanged: _change,
            onArea: _chooseArea,
          ),
          PlanStep.who => WhoStep(
            form: form,
            cost: _cost,
            communities:
                ref.watch(planCommunitiesProvider).value ?? const <PlanLink>[],
            now: now,
            refusal: refusal,
            text: text,
            onChanged: _change,
          ),
        },
      ],
    );
  }

  Widget _preview(PlanForm form) => PlanPreview(
    form: form,
    ownPhoto: ref.watch(
      homeControllerProvider.select((home) => home.value?.ownPhoto),
    ),
    text: _text(),
    isBusy: isBusy,
    onPublish: () => _send(publish: true),
    onSave: () => _send(publish: false),
    onBack: _back,
  );

  Widget _done(PlanForm form, PlanStatus status) => PlanDone(
    form: form,
    status: status,
    isSoon:
        form.startsAt.difference(ref.watch(currentTimeProvider)) < _checkTakes,
    onSee: () => widget.onOpenPlan(ItemRef(form.type.itemType, form.savedId!)),
    onClose: widget.onClose,
  );

  /// What stands here before the page knows enough to ask anything.
  Widget _waiting(AsyncValue<Object?> state, {required VoidCallback onRetry}) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: strings.makePlanTitle, onBack: widget.onClose),
            Expanded(
              child: state.hasError && !state.isLoading
                  ? SingleChildScrollView(
                      child: LoadProblem(
                        error: state.error,
                        onRetry: onRetry,
                        onFinishProfile: widget.onFinishProfile,
                      ),
                    )
                  : Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: strings.homeLoading,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
