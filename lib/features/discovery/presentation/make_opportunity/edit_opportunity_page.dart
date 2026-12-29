import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/make_opportunity_providers.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/opportunity_answers.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/opportunity_news.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/skills_page.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_sheets.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_text.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/discovery/presentation/questions/question_row.dart';

/// Changes the person's own opportunity: its words right here, everything
/// else behind a row.
///
/// The team looks at new words before others see them. One that the team sent
/// back goes to them again.
class EditOpportunityPage extends ConsumerStatefulWidget {
  const EditOpportunityPage({
    required this.id,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String id;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<EditOpportunityPage> createState() =>
      _EditOpportunityPageState();
}

enum _Stage { answers, step, skills, changeWaits, sent }

class _EditOpportunityPageState extends ConsumerState<EditOpportunityPage>
    with ActionRunner, OpportunityAnswers {
  var _isLoaded = false;
  var _stage = _Stage.answers;
  var _step = OpportunityStep.kind;

  /// Where the page with all skills leads back to.
  var _beforeSkills = _Stage.answers;

  /// Whether saving also sends it to the team, who had refused it.
  bool get _sendsAgain =>
      form.wasRefused && form.status == OpportunityStatus.draft;

  @override
  void initState() {
    super.initState();
    ref.listenManual(opportunityAnswersProvider(widget.id), (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
      final answers = next.value;
      if (answers == null || _isLoaded) return;
      _isLoaded = true;
      takeForm(answers);
    });
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async => refreshOpportunity(widget.id);

  void _goTo(_Stage stage, [OpportunityStep? step]) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _stage = stage;
      _step = step ?? _step;
    });
  }

  @override
  void openSkills() {
    _beforeSkills = _stage;
    _goTo(_Stage.skills);
  }

  @override
  void showRefused(OpportunityRefusal refusal) {
    unawaited(AppHaptics.warning());
    refusal.step == OpportunityStep.words
        ? _goTo(_Stage.answers)
        : _goTo(_Stage.step, refusal.step);
  }

  void _back() {
    if (isBusy) return;
    switch (_stage) {
      case _Stage.skills:
        _goTo(_beforeSkills);
      case _Stage.step:
        _goTo(_Stage.answers);
      case _Stage.answers:
        unawaited(_leave());
      case _Stage.changeWaits || _Stage.sent:
        widget.onClose();
    }
  }

  Future<void> _leave() async {
    if (_isLoaded && form.isChanged) {
      final sure = await showConfirmSheet(
        context,
        title: strings.opportunityLeaveEditTitle,
        message: strings.opportunityLeaveEditBody,
        confirmLabel: strings.opportunityLeaveEdit,
        cancelLabel: strings.opportunityLeaveStay,
      );
      if (!sure || !mounted) return;
    }
    widget.onClose();
  }

  Future<void> _save() async {
    if (!form.isChanged && !_sendsAgain) return widget.onClose();
    final publisher = ref.read(opportunityPublisherProvider);
    final sendsAgain = _sendsAgain;
    var waits = false;
    final worked = await trySend(() async {
      if (form.isChanged) {
        waits = await publisher.update(widget.id, form);
        form = form.saved(widget.id);
      }
      if (sendsAgain) await publisher.publish(widget.id);
    }, onRefused: _explainSave);
    if (!mounted) return;
    // The words may be saved although sending them on was refused.
    refreshOpportunity(widget.id);
    if (!worked) return;
    unawaited(ref.read(keptOpportunityProvider).forget(widget.id));
    unawaited(AppHaptics.success());
    if (sendsAgain) return _goTo(_Stage.sent);
    if (waits) return _goTo(_Stage.changeWaits);
    say(strings.opportunityChanged);
    widget.onClose();
  }

  Future<bool> _explainSave(AppException error) async {
    switch (error.code) {
      case 'waiting_for_check':
        say(strings.opportunityWaits);
        return true;
      case 'listing_closed':
        say(strings.opportunityOver);
        return true;
      case 'profile_incomplete':
        final finish = await showProfileNeeded(
          context,
          ref,
          message: strings.opportunityProfilePublish,
        );
        if (finish && mounted) finishProfile();
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final answers = ref.watch(opportunityAnswersProvider(widget.id));
    return PopScope(
      canPop:
          !_isLoaded || _stage == _Stage.changeWaits || _stage == _Stage.sent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.normal,
        child: KeyedSubtree(
          key: ValueKey((_isLoaded, _stage, _step)),
          child: !_isLoaded
              ? _waiting(answers)
              : switch (_stage) {
                  _Stage.answers => _answers(),
                  _Stage.step => _question(),
                  _Stage.skills => SkillsPage(
                    chosen: form.skills,
                    onChanged: (skills) =>
                        changeForm(form.copyWith(skills: skills)),
                    onDone: _back,
                  ),
                  _Stage.changeWaits => OpportunityNews(
                    title: strings.opportunityEditedTitle,
                    message: strings.opportunityEditedBody,
                    actionLabel: strings.opportunitySeeYours,
                    onAction: widget.onClose,
                    onClose: widget.onClose,
                  ),
                  _Stage.sent => OpportunityNews(
                    title: strings.opportunityChecking,
                    message: strings.opportunitySentBody,
                    actionLabel: strings.opportunitySeeYours,
                    onAction: widget.onClose,
                    onClose: widget.onClose,
                  ),
                },
        ),
      ),
    );
  }

  Widget _answers() {
    final text = discoveryText();
    final closesAt = form.deadline ?? form.closesAt;
    final isReady = OpportunityStep.values.every(isAnswered);
    void open(OpportunityStep step) => _goTo(_Stage.step, step);
    return QuestionLayout(
      isFirst: true,
      title: strings.opportunityEdit,
      onBack: _back,
      nextLabel: _sendsAgain
          ? strings.opportunitySaveSend
          : strings.opportunitySave,
      onNext: isReady && !isBusy ? _save : null,
      children: [
        questionOf(OpportunityStep.words),
        const SizedBox(height: AppSpacing.extraLarge),
        QuestionRow(
          label: strings.opportunityEditKind,
          value: form.category?.name ?? '',
          onTap: () => open(OpportunityStep.kind),
        ),
        QuestionRow(
          label: strings.opportunityWhere,
          value: opportunityWhere(form.arrangement, form.area, strings),
          onTap: () => open(OpportunityStep.where),
        ),
        QuestionRow(
          label: strings.opportunitySkills,
          value: form.skills.isEmpty
              ? strings.nowOptional
              : '${form.skills.length}',
          onTap: openSkills,
        ),
        QuestionRow(
          label: strings.opportunityUntil,
          value: closesAt == null
              ? strings.opportunitySixtyDays
              : text.date(closesAt),
          onTap: () => open(OpportunityStep.until),
        ),
        if (form.isPublished) ...[
          const SizedBox(height: AppSpacing.medium),
          StepHelp(strings.opportunityEditNote),
        ],
      ],
    );
  }

  Widget _question() {
    final question = questionOf(_step);
    return QuestionLayout(
      isFirst: false,
      title: strings.opportunityEdit,
      onBack: _back,
      nextLabel: strings.done,
      onNext: isAnswered(_step) ? _back : null,
      children: [question],
    );
  }

  /// What stands here before the answers have loaded.
  Widget _waiting(AsyncValue<OpportunityForm> answers) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          PageBar(title: strings.opportunityEdit, onBack: widget.onClose),
          Expanded(
            child: answers.hasError && !answers.isLoading
                ? SingleChildScrollView(
                    child: LoadProblem(
                      error: answers.error,
                      onRetry: () =>
                          ref.invalidate(opportunityAnswersProvider(widget.id)),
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
