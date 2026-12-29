import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/design_system/widgets/layout/titled_text.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/profile/answer_draft.dart';
import 'package:we_can/features/discovery/presentation/profile/choose_photo.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/show_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_question_view.dart';

/// The steps a profile needs before its owner can meet people, beginning
/// at the first one that is open. Each answer is saved before the next
/// question shows, so stopping half-way loses nothing.
///
/// When nothing is open but others cannot see the profile yet, it asks
/// about that instead.
class FinishProfilePage extends ConsumerStatefulWidget {
  const FinishProfilePage({
    required this.onUsePhoto,
    required this.onClose,
    required this.onSeeProfile,
    required this.onSessionEnded,
    super.key,
  });

  final UsePhoto onUsePhoto;
  final VoidCallback onClose;

  /// Opens the person's own page in place of this one.
  final VoidCallback onSeeProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<FinishProfilePage> createState() => _FinishProfilePageState();
}

class _FinishProfilePageState extends ConsumerState<FinishProfilePage>
    with ActionRunner, AnswerDraft {
  static const _questions = [
    ProfileQuestion.intents,
    ProfileQuestion.interests,
    ProfileQuestion.area,
    ProfileQuestion.about,
  ];

  /// Which step shows. Null until the profile is there. The one behind the
  /// last question is the photo.
  int? _step;
  var _isDone = false;
  var _wasFinished = false;

  static final int _photoStep = _questions.length;
  static final int _count = _questions.length + 1;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() {}

  void _begin(ProfileData data) {
    final open = data.open.firstOrNull;
    _wasFinished = data.profile.missing.isEmpty;
    _isDone = open == null;
    _step = open?.index ?? _photoStep;
    beginText(data);
    if (data.profile.isVisible) {
      // Finished on another phone, so there is nothing to ask.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSeeProfile();
      });
    }
  }

  void _goTo(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
  }

  Future<void> _next(ProfileData data) async {
    if (!await save(data) || !mounted) return;
    final open = ref.read(profileControllerProvider).value?.open ?? const [];
    final next = _step! + 1;
    if (next == _photoStep && !open.contains(ProfileStep.photo)) {
      setState(() => _isDone = true);
    } else {
      _goTo(next);
    }
  }

  Future<void> _back(ProfileData data) async {
    if (isBusy) return;
    final step = _step!;
    if (_isDone || step == 0) return _later(data);
    _goTo(step - 1);
  }

  /// Leaves. An answer that can be kept is saved without asking.
  Future<void> _later(ProfileData data) async {
    if (isBusy) return;
    final step = _step!;
    if (!_isDone && step < _photoStep) {
      final question = _questions[step];
      final canSave =
          refusal == null &&
          canSaveAnswer(question, answersOf(data), isVisible: false);
      if (canSave ? !await save(data) : !await mayLeave(data, question)) {
        return;
      }
    }
    if (mounted) widget.onClose();
  }

  Future<void> _choosePhoto() async {
    if (isBusy) return;
    final sent = await choosePhoto(
      ref,
      use: widget.onUsePhoto,
      onUnreadable: () => say(_strings.coverNotReadable),
    );
    if (sent && mounted) setState(() => _isDone = true);
  }

  @override
  Widget build(BuildContext context) => ProfileFrame(
    onBack: widget.onClose,
    onSessionEnded: widget.onSessionEnded,
    builder: (context, data) {
      if (_step == null) _begin(data);
      if (_wasFinished) {
        return ShowProfilePage(
          onClose: widget.onClose,
          onFinishProfile: () => setState(() => _begin(data)),
          onSessionEnded: widget.onSessionEnded,
        );
      }
      return PopScope(
        canPop: _isDone,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_back(data));
        },
        child: _isDone
            ? _done()
            : _step == _photoStep
            ? _photo(data)
            : _question(data, _step!),
      );
    },
  );

  Widget _question(ProfileData data, int step) => ProfileQuestionView(
    question: _questions[step],
    data: data,
    answers: answersOf(data),
    bio: bio,
    refusal: refusal,
    isBusy: isBusy,
    isFirst: step == 0,
    step: _strings.profileStepOf(step + 1, _count),
    later: (label: _strings.profileLater, onTap: () => _later(data)),
    onChanged: change,
    onBack: () => _back(data),
    buttonLabel: _strings.profileNext,
    onDone: () => _next(data),
  );

  Widget _photo(ProfileData data) {
    final strings = _strings;
    return SheetPage(
      toolbar: _StepBar(
        step: strings.profileStepOf(_count, _count),
        onBack: () => _back(data),
      ),
      toolbarHeight: PlanToolbar.height,
      top: FeatureWords(
        first: strings.profileShowYour,
        second: strings.profileFace,
        message: strings.profileMeeting,
      ),
      buttons: [
        WeCanButton(label: strings.coverChoose, onPressed: _choosePhoto),
        WeCanButton(
          label: strings.profileLater,
          kind: WeCanButtonKind.tonal,
          onPressed: widget.onClose,
        ),
      ],
      child: _paragraphs([
        (strings.profileOnePhoto, strings.profileOnePhotoBody),
        (strings.profileByTeam, strings.profileByTeamBody),
      ]),
    );
  }

  Widget _done() {
    final strings = _strings;
    return SheetPage(
      toolbar: PlanToolbar(onClose: widget.onClose),
      toolbarHeight: PlanToolbar.height,
      top: FeatureWords(
        first: strings.profileThatIs,
        second: strings.profileEverything,
        message: strings.profileDoneBody,
      ),
      buttons: [
        WeCanButton(
          label: strings.profileLookAround,
          onPressed: widget.onClose,
        ),
        WeCanButton(
          label: strings.profileSee,
          kind: WeCanButtonKind.tonal,
          onPressed: widget.onSeeProfile,
        ),
      ],
      child: _paragraphs([
        (strings.profileUntilThen, strings.profileUntilThenBody),
        (strings.profileAfterThat, strings.profileAfterThatBody),
      ]),
    );
  }

  static Widget _paragraphs(List<(String, String)> all) => PageInset(
    child: Column(
      spacing: AppSpacing.mediumLarge,
      children: [
        for (final (title, body) in all) TitledText(title: title, body: body),
      ],
    ),
  );
}

/// The way back on navy, with the number of the step in the middle.
class _StepBar extends StatelessWidget {
  const _StepBar({required this.step, required this.onBack});

  final String step;
  final VoidCallback onBack;

  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.medium,
      vertical: AppSpacing.extraSmall,
    ),
    child: Row(
      children: [
        RoundIconButton(
          icon: AppIcons.back,
          label: AppLocalizations.of(context).backLabel,
          onPhoto: true,
          onTap: onBack,
        ),
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: Text(
              step,
              textAlign: TextAlign.center,
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(AppPanelColors.of(context).onFeatureSecondary),
            ),
          ),
        ),
        // Keeps the number in the middle.
        const SizedBox(width: AppSpacing.minTapTarget),
      ],
    ),
  );
}
