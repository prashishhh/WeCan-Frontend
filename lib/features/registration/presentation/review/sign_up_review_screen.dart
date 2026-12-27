import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/failure_view.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/registration/domain/sign_up_review.dart';
import 'package:we_can/features/registration/presentation/password/create_password_screen.dart';
import 'package:we_can/features/registration/presentation/review/sign_up_review_controller.dart';

/// Shown when the server holds a finished sign-up back until the team has
/// looked at it: the person writes a short explanation and sends it.
///
/// The server gives no reason and answers only when the person signs up
/// again with the same contact, so the screen says exactly that.
class SignUpReviewScreen extends ConsumerStatefulWidget {
  const SignUpReviewScreen({
    required this.status,
    required this.onBack,
    required this.onDone,
    required this.onNotNeeded,
    required this.onSessionExpired,
    super.key,
  });

  /// Where the review stands when the screen opens.
  final SignUpReviewStatus status;

  final VoidCallback onBack;

  /// Called to leave once the request is sent or was refused.
  final VoidCallback onDone;

  /// Called when nothing holds the sign-up back any more.
  final VoidCallback onNotNeeded;

  /// Called when the registration token expired; sign-up restarts.
  final VoidCallback onSessionExpired;

  @override
  ConsumerState<SignUpReviewScreen> createState() => _SignUpReviewScreenState();
}

class _SignUpReviewScreenState extends ConsumerState<SignUpReviewScreen> {
  final _explanation = TextEditingController();

  @override
  void dispose() {
    _explanation.dispose();
    super.dispose();
  }

  void _onState(SignUpReviewState? previous, SignUpReviewState next) {
    if (previous?.outcome == next.outcome) return;
    switch (next.outcome) {
      case SignUpReviewOutcome.notNeeded:
        widget.onNotNeeded();
      case SignUpReviewOutcome.sessionExpired:
        widget.onSessionExpired();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = signUpReviewControllerProvider(widget.status);
    ref.listen(provider, _onState);
    final state = ref.watch(provider);
    final strings = AppLocalizations.of(context);

    if (state.status != SignUpReviewStatus.notRequested) {
      final waiting = state.status == SignUpReviewStatus.waiting;
      return FailureView(
        title: waiting ? strings.reviewSentTitle : strings.reviewRefusedTitle,
        message: waiting ? strings.reviewSentBody : strings.reviewRefusedBody,
        backLabel: strings.doneAction,
        onBack: widget.onDone,
      );
    }

    void send() {
      FocusScope.of(context).unfocus();
      ref.read(provider.notifier).send(_explanation.text);
    }

    return StepScaffold(
      step: CreatePasswordScreen.step,
      totalSteps: CreatePasswordScreen.totalSteps,
      stepLabel: strings.stepOf(
        CreatePasswordScreen.step,
        CreatePasswordScreen.totalSteps,
      ),
      title: strings.reviewTitle,
      subtitle: strings.reviewBody,
      backLabel: strings.backLabel,
      onBack: widget.onBack,
      body: WeCanTextField(
        label: strings.reviewLabel,
        hint: strings.reviewHint,
        error: switch (state.problem) {
          SignUpReviewProblem.tooManyRequests => strings.tooManyAttempts,
          SignUpReviewProblem.connection => strings.connectionProblem,
          null => null,
        },
        controller: _explanation,
        enabled: !state.sending,
        minLines: 4,
        maxLines: 8,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          LengthLimitingTextInputFormatter(
            SignUpReviewStatus.explanationMaxLength,
          ),
        ],
        onChanged: (_) => setState(() {}),
      ),
      action: WeCanButton(
        label: strings.reviewSend,
        kind: WeCanButtonKind.dark,
        loading: state.sending,
        onPressed: _explanation.text.trim().isEmpty ? null : send,
      ),
    );
  }
}
