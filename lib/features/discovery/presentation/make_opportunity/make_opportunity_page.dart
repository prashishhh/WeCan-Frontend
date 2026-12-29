import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/leave_sheet.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/opportunity_answers.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_news.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_preview.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/skills_page.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_sheets.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_text.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// Makes an opportunity: four short questions, and a look at what others
/// will see.
///
/// Nothing is sent before the last page. Until then the answers stay on the
/// phone, also when the app closes, and the next visit goes on from there.
class MakeOpportunityPage extends ConsumerStatefulWidget {
  const MakeOpportunityPage({
    required this.onClose,
    required this.onSee,
    required this.onSeeYours,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onClose;

  /// Opens the page of the new one, in the place of this one.
  final ValueChanged<String> onSee;

  /// Leads to everything the person made.
  final VoidCallback onSeeYours;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<MakeOpportunityPage> createState() =>
      _MakeOpportunityPageState();
}

enum _Stage { questions, skills, preview, sent, saved, enough }

class _MakeOpportunityPageState extends ConsumerState<MakeOpportunityPage>
    with ActionRunner, OpportunityAnswers {
  late final AppLifecycleListener _lifecycle;

  var _stage = _Stage.questions;
  var _step = OpportunityStep.kind;

  /// When the next one can be made, after too many in a day.
  DateTime? _nextAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _keep);
    unawaited(_goOn());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async {}

  /// Takes up what was left unfinished, at the first open question.
  Future<void> _goOn() async {
    final kept = await ref.read(opportunityFormStoreProvider)?.read();
    // Somebody who is quicker than the storage keeps what they chose.
    if (kept == null || !mounted || !form.isEmpty) return;
    takeForm(kept);
    setState(
      () => _step = kept.category == null
          ? OpportunityStep.kind
          : !kept.hasWords
          ? OpportunityStep.words
          : OpportunityStep.where,
    );
  }

  /// Writes the answers to the phone, unless the backend has all of them.
  void _keep() {
    if (_stage == _Stage.sent || _stage == _Stage.saved) return;
    final store = ref.read(opportunityFormStoreProvider);
    final isSaved = form.savedId != null && !form.isChanged;
    unawaited(isSaved || form.isEmpty ? store?.clear() : store?.save(form));
  }

  void _goTo(_Stage stage, [OpportunityStep? step]) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _stage = stage;
      _step = step ?? _step;
    });
    _keep();
  }

  @override
  void openSkills() => _goTo(_Stage.skills);

  @override
  void showRefused(OpportunityRefusal refusal) {
    unawaited(AppHaptics.warning());
    _goTo(_Stage.questions, refusal.step);
  }

  void _back() {
    if (isBusy) return;
    switch (_stage) {
      case _Stage.sent || _Stage.saved || _Stage.enough:
        widget.onClose();
      case _Stage.preview:
        _goTo(_Stage.questions, OpportunityStep.until);
      case _Stage.skills:
        _goTo(_Stage.questions, OpportunityStep.where);
      case _Stage.questions when _step == OpportunityStep.kind:
        unawaited(_leave());
      case _Stage.questions:
        _goTo(_Stage.questions, OpportunityStep.values[_step.index - 1]);
    }
  }

  Future<void> _leave() async {
    final hasWords = !form.isEmpty && (form.savedId == null || form.isChanged);
    if (!hasWords) {
      _keep();
      return widget.onClose();
    }
    final choice = await showLeaveSheet(context);
    if (!mounted) return;
    switch (choice) {
      case LeaveChoice.keep:
        _keep();
        widget.onClose();
      case LeaveChoice.discard:
        unawaited(ref.read(opportunityFormStoreProvider)?.clear());
        widget.onClose();
      case LeaveChoice.stay || null:
        break;
    }
  }

  /// Saves it as a draft, and then sends it to the team if [publish]. When
  /// only the second part fails, the next try goes on from the draft.
  Future<void> _send({required bool publish}) async {
    final publisher = ref.read(opportunityPublisherProvider);
    final worked = await trySend(() async {
      final saved = await saveOpportunity(
        publisher,
        form,
        onSending: _remember,
      );
      _remember(saved);
      if (publish) await publisher.publish(saved.savedId!);
    }, onRefused: (error) => _explainSend(error, publish: publish));
    // A draft may be there although sending it on was refused.
    if (mounted && form.savedId != null) refreshOpportunity(form.savedId);
    if (!worked || !mounted) return;
    unawaited(AppHaptics.success());
    unawaited(ref.read(opportunityFormStoreProvider)?.clear());
    setState(() => _stage = publish ? _Stage.sent : _Stage.saved);
  }

  /// Keeps what is known about the draft, also when the page is gone before
  /// an answer arrives.
  void _remember(OpportunityForm form) {
    this.form = form;
    if (mounted) _keep();
  }

  Future<bool> _explainSend(AppException error, {required bool publish}) async {
    final isSaved = form.savedId != null;
    if (error.failure == AppFailure.rateLimited) {
      final wait = error.retryAfter;
      _nextAt = wait == null ? null : ref.read(clockProvider)().add(wait);
      _goTo(_Stage.enough);
      return true;
    }
    if (isAboutConnection(error)) {
      final again = await showNewsSheet(
        context,
        title: strings.opportunityOfflineTitle,
        message: strings.opportunityOfflineBody,
        actionLabel: strings.tryAgain,
        closeLabel: strings.close,
      );
      if (again && mounted) unawaited(_send(publish: publish));
      return true;
    }
    switch (error.code) {
      case 'profile_incomplete':
        final finish = await showProfileNeeded(
          context,
          ref,
          message: isSaved
              ? strings.opportunityProfilePublish
              : strings.opportunityProfileKept,
        );
        if (finish && mounted) finishProfile();
        return true;
      case 'profile_hidden':
        final show = await showNewsSheet(
          context,
          title: strings.opportunityHiddenTitle,
          message: isSaved
              ? strings.opportunityHiddenPublish
              : strings.opportunityHiddenKept,
          actionLabel: strings.opportunityHiddenShow,
          closeLabel: strings.notNow,
        );
        if (show && mounted) finishProfile();
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: switch (_stage) {
      _Stage.sent || _Stage.saved || _Stage.enough => true,
      _ => false,
    },
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: AnimatedSwitcher(
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.normal,
      child: KeyedSubtree(
        key: ValueKey((_stage, _step)),
        child: switch (_stage) {
          _Stage.questions => _question(),
          _Stage.skills => SkillsPage(
            chosen: form.skills,
            onChanged: (skills) => changeForm(form.copyWith(skills: skills)),
            onDone: _back,
          ),
          _Stage.preview => _preview(),
          _Stage.sent => OpportunityNews(
            title: strings.opportunityChecking,
            message: strings.opportunitySentBody,
            actionLabel: strings.opportunitySeeYours,
            onAction: () => widget.onSee(form.savedId!),
            onClose: widget.onClose,
          ),
          _Stage.saved => OpportunityNews(
            title: strings.opportunitySavedTitle,
            message: strings.opportunitySavedBody,
            actionLabel: strings.opportunitySeeDraft,
            onAction: () => widget.onSee(form.savedId!),
            closeLabel: strings.done,
            onClose: widget.onClose,
          ),
          _Stage.enough => OpportunityNews(
            title: strings.opportunityThreeTitle,
            message: switch (_nextAt) {
              final moment? => strings.opportunityThreeBody(
                opportunityWhen(moment, discoveryText()),
              ),
              null => strings.opportunityThreeLater,
            },
            actionLabel: strings.opportunitySeeAllYours,
            onAction: widget.onSeeYours,
            onClose: widget.onClose,
          ),
        },
      ),
    ),
  );

  Widget _question() {
    final question = questionOf(_step);
    final isLast = _step == OpportunityStep.until;
    return QuestionLayout(
      isFirst: _step == OpportunityStep.kind,
      title: strings.opportunityStep(_step.index + 1),
      onBack: _back,
      nextLabel: isLast ? strings.opportunitySeeHow : null,
      onNext: !isAnswered(_step)
          ? null
          : isLast
          ? () => _goTo(_Stage.preview)
          : () => _goTo(
              _Stage.questions,
              OpportunityStep.values[_step.index + 1],
            ),
      children: [question],
    );
  }

  Widget _preview() => OpportunityPreview(
    form: form,
    name:
        ref.watch(ownNamesProvider).value?.displayName ??
        strings.opportunityYou,
    photo: ref.watch(
      homeControllerProvider.select((home) => home.value?.ownPhoto),
    ),
    text: discoveryText(),
    isBusy: isBusy,
    onSend: () => _send(publish: true),
    onSave: () => _send(publish: false),
    onBack: _back,
  );
}
