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
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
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
/// by the backend already, so leaving asks first instead. One that others
/// see already is only saved, not published again.
class MakePlanPage extends ConsumerStatefulWidget {
  const MakePlanPage({
    required this.onOpen,
    required this.onClose,
    required this.onOpenPlan,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.draft,
    this.community,
    super.key,
  });

  /// Opens a page over this one, such as the cover or somebody's profile.
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;

  /// The person's own plan to change. Null makes a new plan.
  final ItemRef? draft;

  /// The community a new plan is for. Its members see the plan, unless the
  /// person chooses otherwise.
  final PlanLink? community;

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
        community: widget.community,
        visibility: widget.community == null
            ? PlanVisibility.everyone
            : PlanVisibility.community,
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
        message: _form!.isPublished
            ? strings.makePlanLeavePlanBody
            : strings.makePlanLeaveBody,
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
    final savedText = AppLocalizations.of(context).makePlanSaved;
    PlanStatus? status;
    if (!await _try(() async {
      final saved = await savePlan(maker, _form!, onSending: _remember);
      _remember(saved);
      if (publish) status = await maker.publish(saved.type, saved.savedId!);
    })) {
      return;
    }
    _forget();
    _refreshPlans();
    if (widget.draft == null && !publish) {
      ref.read(planToShowProvider.notifier).show(_savedRef!);
    }
    if (!publish) {
      say(savedText);
      widget.onClose();
      return;
    }
    unawaited(AppHaptics.success());
    setState(() {
      _status = status;
      _stage = _Stage.done;
    });
  }

  /// Saves what was changed in a plan that others see already.
  Future<void> _saveChanges() async {
    final form = _form!;
    final strings = AppLocalizations.of(context);
    if (!form.isChanged) return widget.onClose();
    var waits = false;
    if (!await _try(() async {
      waits = await ref.read(planMakerProvider).update(form.savedId!, form);
    })) {
      return;
    }
    _form = form.saved(form.savedId!);
    _refreshPlans();
    unawaited(AppHaptics.success());
    say(waits ? strings.makePlanChangeWaits : strings.makePlanChanged);
    widget.onClose();
  }

  /// A cover belongs to a plan that is saved, so the draft comes first.
  Future<void> _openCover() async {
    final maker = ref.read(planMakerProvider);
    if (!await _try(
      () async =>
          _remember(await savePlan(maker, _form!, onSending: _remember)),
    )) {
      return;
    }
    _refreshPlans();
    setState(() {});
    widget.onOpen(PlanPartDestination(_savedRef!, PlanPart.cover));
  }

  /// The plan on the backend, once it is there.
  ItemRef? get _savedRef => switch (_form) {
    PlanForm(:final type, savedId: final id?) => ItemRef(type.itemType, id),
    _ => null,
  };

  void _refreshPlans() {
    ref
      ..invalidate(plansProvider)
      ..invalidate(communityPlansProvider)
      ..invalidate(homeControllerProvider);
    if (_savedRef case final plan?) {
      ref.invalidate(itemControllerProvider(plan));
    }
  }

  /// Runs [send] and leads back to the answer that was refused. Returns
  /// whether it worked.
  Future<bool> _try(Future<void> Function() send) async {
    AppException? refused;
    final worked = await run(() async {
      try {
        await send();
      } on AppException catch (error) {
        if (!_canExplain(error)) rethrow;
        refused = error;
      }
    });
    if (!mounted) return false;
    if (refused case final error?) {
      _explainRefusal(error);
      return false;
    }
    return worked;
  }

  /// Keeps what is known about the draft, also when the page is gone before
  /// an answer arrives.
  void _remember(PlanForm form) {
    _form = form;
    if (mounted) _keep();
  }

  bool get _isPublished => _form?.isPublished ?? false;

  bool _canExplain(AppException error) {
    if (!mounted) return false;
    final strings = AppLocalizations.of(context);
    return planRefusal(error, strings, isPublished: _isPublished) != null ||
        planFailureText(error, strings) != null;
  }

  void _explainRefusal(AppException error) {
    final strings = AppLocalizations.of(context);
    final refusal = planRefusal(error, strings, isPublished: _isPublished);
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
                !form.isPublished &&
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

  Widget _preview(PlanForm form) {
    final saved = _savedRef;
    final event = saved != null && form.type == PlanType.event
        ? ref.watch(
            itemControllerProvider(saved).select(
              (state) => switch (state.value?.details) {
                final EventDetails event => event,
                _ => null,
              },
            ),
          )
        : null;
    final categories = ref.watch(planCategoriesProvider).value;
    return PlanPreview(
      form: form,
      ownPhoto: ref.watch(
        homeControllerProvider.select((home) => home.value?.ownPhoto),
      ),
      cover: switch (event?.newCover) {
        (:final links, isRefused: false, refusal: _) => links,
        _ => event?.item.cover,
      },
      category:
          categories
              ?.where((category) => category.code == form.category)
              .firstOrNull
              ?.name ??
          '',
      text: _text(),
      isBusy: isBusy,
      onPublish: () => _send(publish: true),
      onSave: () => form.isPublished ? _saveChanges() : _send(publish: false),
      onCover: _openCover,
      onBack: _back,
    );
  }

  Widget _done(PlanForm form, PlanStatus status) => PlanDone(
    plan: _savedRef!,
    status: status,
    isSoon:
        form.startsAt.difference(ref.watch(currentTimeProvider)) < _checkTakes,
    onSee: () => widget.onOpenPlan(_savedRef!),
    onOpen: widget.onOpen,
    onClose: widget.onClose,
    onSessionEnded: widget.onSessionEnded,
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
