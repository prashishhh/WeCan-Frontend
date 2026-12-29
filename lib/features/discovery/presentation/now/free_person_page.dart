import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/answer_sheet.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/free_person_view.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_problem.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// Somebody who is free right now, and a button to ask them to meet.
class FreePersonPage extends ConsumerStatefulWidget {
  const FreePersonPage({
    required this.sessionId,
    required this.onOpenProfile,
    required this.onSeeOthers,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  final String sessionId;

  /// What the list knew. It is shown while the page loads.
  final FreePerson? preview;

  /// Called with the id of the person.
  final ValueChanged<String> onOpenProfile;
  final VoidCallback onSeeOthers;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<FreePersonPage> createState() => _FreePersonPageState();
}

class _FreePersonPageState extends ConsumerState<FreePersonPage>
    with ActionRunner, PersonSafety, NowSafety {
  final _note = TextEditingController();
  String? _noteError;
  var _isAsked = false;

  FreePeopleController get _people =>
      ref.read(freePeopleControllerProvider.notifier);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  void close() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async {
    ref.invalidate(freePersonProvider(widget.sessionId));
    unawaited(_people.refreshQuietly());
  }

  Future<void> _ask() async {
    FocusManager.instance.primaryFocus?.unfocus();
    AppException? aboutNote;
    final sent = await run(() async {
      try {
        await _people.invite(widget.sessionId, note: _note.text.trim());
      } on AppException catch (error) {
        if (isAboutText(error)) {
          aboutNote = error;
        } else if (error.code == 'already_invited') {
          // Another phone was faster. It is what the person wanted.
          _people.markInvited(widget.sessionId);
        } else {
          rethrow;
        }
      }
    });
    if (!sent || !mounted) return;
    if (aboutNote case final refusal?) {
      setState(
        () => _noteError = actionFailureText(
          refusal,
          AppLocalizations.of(context),
        ),
      );
      return;
    }
    unawaited(AppHaptics.success());
    setState(() => _isAsked = true);
    // One request less is left, and one more is under "Sent".
    unawaited(ref.read(nowControllerProvider.notifier).reload());
  }

  Future<void> _connect(FreePerson free) async {
    final sent = await run(
      () => ref
          .read(itemRepositoryProvider)
          .sendConnectionRequest(free.person.userId),
    );
    if (sent && mounted) await reload();
  }

  Future<void> _answer(FreePerson free, String requestId) async {
    final accept = await showAnswerSheet(context, name: free.person.name);
    if (accept == null || !mounted) return;
    final answered = await run(
      () => ref
          .read(itemRepositoryProvider)
          .answerConnectionRequest(requestId, accept: accept),
    );
    if (answered && mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the list alive, so a request shows there as well.
    ref.watch(freePeopleControllerProvider.select((_) => null));
    final state = ref.watch(freePersonProvider(widget.sessionId));
    ref.listen(freePersonProvider(widget.sessionId), (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final isGone = switch (state.error) {
      AppException(failure: AppFailure.notFound) => true,
      _ => false,
    };
    // Without a connection the page keeps what the list knew.
    final free = isGone && !_isAsked ? null : state.value ?? widget.preview;
    if (free == null) return _withoutPerson(state);
    final now = ref.watch(currentTimeProvider);
    return FreePersonView(
      free: free,
      isAsked: _isAsked || free.isInvited,
      isBusy: isBusy,
      requestsLeft: ref.watch(
        nowControllerProvider.select((own) => own.value?.own.invitationsLeft),
      ),
      now: now,
      text: DiscoveryText(context, today: ref.watch(todayProvider)),
      note: _note,
      noteError: _noteError,
      onNoteChanged: () => setState(() => _noteError = null),
      onAsk: _ask,
      onOpenProfile: () => widget.onOpenProfile(free.person.userId),
      onConnect: () => _connect(free),
      onAnswer: (requestId) => _answer(free, requestId),
      onReport: () =>
          reportNow(NowReportTarget(NowReportKind.session, free.sessionId)),
      onBlock: () => blockPerson(free.person.name, free.person.userId),
      onClose: widget.onClose,
    );
  }

  Widget _withoutPerson(AsyncValue<FreePerson> state) {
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
                        onRetry: reload,
                        onFinishProfile: widget.onFinishProfile,
                        onSeeOthers: widget.onSeeOthers,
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
