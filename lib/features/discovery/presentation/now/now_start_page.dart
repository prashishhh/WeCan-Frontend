import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_problem.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/start_preview_step.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/start_time_step.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/start_words_step.dart';

/// Says that the person is free, in three short steps: what they feel like,
/// for how long and who may know, and a look at what others will see.
///
/// It starts with what they said last time, except for the note, which was
/// about that moment.
class NowStartPage extends ConsumerStatefulWidget {
  const NowStartPage({
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  /// Called when the person is free, or changed their mind.
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<NowStartPage> createState() => _NowStartPageState();
}

enum _Step { words, time, preview }

class _NowStartPageState extends ConsumerState<NowStartPage> with ActionRunner {
  final _note = TextEditingController();
  var _step = _Step.words;

  /// Null until the last choices are known.
  NowChoices? _choices;
  String? _noteError;

  NowController get _controller => ref.read(nowControllerProvider.notifier);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.reload();

  static NowChoices _startWith(NowData data) {
    final last = data.own.choices;
    return NowChoices(
      minutes: NowChoices.lengths.contains(last.minutes)
          ? last.minutes
          : const NowChoices().minutes,
      intents: last.intents,
      category: data.categories.any((one) => one.code == last.category)
          ? last.category
          : null,
      audience: last.audience,
      area: last.area,
    );
  }

  void _change({
    int? minutes,
    Set<NowIntent>? intents,
    NowAudience? audience,
    ({String? code})? category,
    AreaChoice? area,
  }) {
    final now = _choices!;
    setState(
      () => _choices = NowChoices(
        minutes: minutes ?? now.minutes,
        intents: intents ?? now.intents,
        category: category == null ? now.category : category.code,
        audience: audience ?? now.audience,
        area: area == null ? now.area : area.area,
      ),
    );
  }

  void _toggleIntent(NowIntent intent) {
    final chosen = {..._choices!.intents};
    if (!chosen.remove(intent)) chosen.add(intent);
    _change(intents: chosen);
  }

  void _goTo(_Step step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
  }

  void _back() => switch (_step) {
    _Step.words => widget.onClose(),
    _Step.time => _goTo(_Step.words),
    _Step.preview => _goTo(_Step.time),
  };

  Future<void> _chooseArea() async {
    final choice = await showAreaPicker(
      context,
      isAway: _choices!.area != null,
    );
    if (choice != null && mounted) _change(area: choice);
  }

  Future<void> _start() async {
    final choices = _choices!;
    AppException? aboutNote;
    final started = await run(() async {
      try {
        await _controller.start(
          NowChoices(
            minutes: choices.minutes,
            intents: choices.intents,
            category: choices.category,
            note: _note.text.trim(),
            audience: choices.audience,
            area: choices.area,
          ),
        );
      } on AppException catch (error) {
        if (!isAboutText(error)) rethrow;
        aboutNote = error;
      }
    });
    if (!mounted) return;
    if (aboutNote case final refusal?) {
      _noteError = actionFailureText(refusal, AppLocalizations.of(context));
      _goTo(_Step.words);
      return;
    }
    // Another phone may have been faster. There is nothing to start then.
    final isFree = ref.read(nowControllerProvider).value?.own.session != null;
    if (started) unawaited(AppHaptics.success());
    if (started || isFree) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(nowControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(nowControllerProvider);
    final data = state.value;
    if (data == null) return _withoutData(state);
    final choices = _choices ??= _startWith(data);
    return PopScope(
      canPop: _step == _Step.words,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.normal,
        child: KeyedSubtree(key: ValueKey(_step), child: _page(data, choices)),
      ),
    );
  }

  Widget _page(NowData data, NowChoices choices) {
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final area = choices.area ?? data.own.area;
    return switch (_step) {
      _Step.words => StartWordsStep(
        note: _note,
        noteError: _noteError,
        categories: data.categories,
        category: choices.category,
        intents: choices.intents,
        onNoteChanged: () => setState(() => _noteError = null),
        onCategory: (code) =>
            _change(category: (code: code == choices.category ? null : code)),
        onIntent: _toggleIntent,
        onBack: _back,
        onNext: () => _goTo(_Step.time),
      ),
      _Step.time => StartTimeStep(
        minutes: choices.minutes,
        audience: choices.audience,
        areaName: area?.name,
        now: now,
        text: text,
        onMinutes: (minutes) => _change(minutes: minutes),
        onAudience: (audience) => _change(audience: audience),
        onArea: _chooseArea,
        onBack: _back,
        // A session is always in an area.
        onNext: area == null ? _chooseArea : () => _goTo(_Step.preview),
      ),
      _Step.preview => StartPreviewStep(
        details: _details(data, choices, area!, now),
        ownPhoto: ref.watch(
          homeControllerProvider.select((home) => home.value?.ownPhoto),
        ),
        now: now,
        text: text,
        isBusy: isBusy,
        onStart: _start,
        onBack: _back,
      ),
    };
  }

  NowDetails _details(
    NowData data,
    NowChoices choices,
    Area area,
    DateTime now,
  ) => NowDetails(
    intents: [
      for (final intent in NowIntent.values)
        if (choices.intents.contains(intent)) intent,
    ],
    category: data.categories.cast<Choice?>().firstWhere(
      (one) => one?.code == choices.category,
      orElse: () => null,
    ),
    note: _note.text.trim(),
    area: area,
    audience: choices.audience,
    minutes: choices.minutes,
    endsAt: now.add(Duration(minutes: choices.minutes)),
  );

  Widget _withoutData(AsyncValue<NowData> state) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: strings.nowName, onBack: widget.onClose),
            Expanded(
              child: state.hasError && !state.isLoading
                  ? SingleChildScrollView(
                      child: NowProblem(
                        error: state.error,
                        onRetry: () => ref.invalidate(nowControllerProvider),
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
