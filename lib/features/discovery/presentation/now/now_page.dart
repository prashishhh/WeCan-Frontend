import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_problem.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_session_view.dart';
import 'package:we_can/features/discovery/presentation/now/now_start_form.dart';

/// The person's own WE CAN NOW: a form while they are not free, and their
/// session while it runs. When the time is over, the form comes back.
class NowPage extends ConsumerStatefulWidget {
  const NowPage({
    required this.onClose,
    required this.onSeeOthers,
    required this.onOpenInvitations,
    required this.onOpenChat,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onClose;
  final VoidCallback onSeeOthers;
  final VoidCallback onOpenInvitations;
  final VoidCallback onOpenChat;

  /// Called when being seen needs a finished profile first.
  final VoidCallback onFinishProfile;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<NowPage> createState() => _NowPageState();
}

class _NowPageState extends ConsumerState<NowPage> with ActionRunner {
  NowController get _controller => ref.read(nowControllerProvider.notifier);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.reload();

  Future<AppException?> _start(NowChoices choices) async {
    AppException? aboutNote;
    final started = await run(() async {
      try {
        await _controller.start(choices);
      } on AppException catch (error) {
        if (!_isAboutNote(error)) rethrow;
        aboutNote = error;
      }
    });
    if (aboutNote != null) return aboutNote;
    if (started && mounted) {
      unawaited(AppHaptics.success());
      widget.onClose();
    }
    return null;
  }

  static bool _isAboutNote(AppException error) =>
      error.code == 'contact_details_not_allowed' ||
      error.code == 'text_not_allowed';

  Future<void> _end(String sessionId) async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.nowEndTitle,
      message: strings.nowEndBody,
      confirmLabel: strings.nowEnd,
      cancelLabel: strings.notNow,
    );
    if (!sure || !mounted) return;
    final ended = await run(() => _controller.end(sessionId));
    if (ended && mounted) widget.onClose();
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
    if (data == null) {
      if (state.hasError && !state.isLoading) {
        final error = state.error;
        return ItemProblem(
          failure: error is AppException
              ? error.failure
              : AppFailure.unexpected,
          onRetry: () => ref.invalidate(nowControllerProvider),
          onClose: widget.onClose,
        );
      }
      return Scaffold(
        backgroundColor: AppPanelColors.of(context).midnight,
        body: const Center(child: ItemLoading()),
      );
    }
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final session = data.own.session;
    if (session == null || !session.isOpenAt(now)) {
      return NowStartForm(
        data: data,
        now: now,
        text: text,
        isBusy: isBusy,
        onStart: _start,
        onSeeOthers: widget.onSeeOthers,
        onClose: widget.onClose,
      );
    }
    return NowSessionView(
      own: data.own,
      session: session,
      now: now,
      text: text,
      isBusy: isBusy,
      onOpenInvitations: widget.onOpenInvitations,
      onOpenChat: widget.onOpenChat,
      onSeeOthers: widget.onSeeOthers,
      onPause: () => run(() => _controller.pause(session.id)),
      onResume: () => run(() => _controller.resume(session.id)),
      onEnd: () => _end(session.id),
      onClose: widget.onClose,
    );
  }
}
