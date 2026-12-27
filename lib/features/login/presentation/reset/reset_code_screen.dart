import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/code_input.dart';
import 'package:we_can/design_system/widgets/inputs/paste_code_button.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';
import 'package:we_can/features/login/presentation/reset/password_reset_controller.dart';
import 'package:we_can/features/login/presentation/reset/reset_problem_text.dart';

/// Step 2 of a password reset: asks for the six-digit code.
///
/// It says where the code went without saying whether an account exists,
/// as the server does. The code is checked when the sixth digit arrives,
/// pasted or typed, and a new one can be sent once the wait is over.
class ResetCodeScreen extends ConsumerStatefulWidget {
  const ResetCodeScreen({
    required this.onBack,
    required this.onVerified,
    super.key,
  });

  /// Back to step 1, to use another email address or number.
  final VoidCallback onBack;
  final VoidCallback onVerified;

  static const step = 2;
  static const totalSteps = 3;
  static const codeLength = 6;

  @override
  ConsumerState<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends ConsumerState<ResetCodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _ticker;

  PasswordResetController get _controller =>
      ref.read(passwordResetControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Redraws the countdowns once a second.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _verify() => _controller.verify(_code.text);

  void _pasted(String code) {
    _code.text = code;
    _controller.clearProblem();
    _verify();
  }

  void _nothingToPaste() {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).noCodeToPaste)),
      );
  }

  void _onState(PasswordResetState? previous, PasswordResetState next) {
    if (previous?.clearCount != next.clearCount) {
      _code.clear();
      _focus.requestFocus();
    }
    if (next.stage == ResetStage.choosePassword &&
        previous?.stage == ResetStage.enterCode) {
      _focus.unfocus();
      widget.onVerified();
    }
  }

  static String _clock(Duration left) {
    final seconds = math.max(0, left.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(passwordResetControllerProvider, _onState);
    final state = ref.watch(passwordResetControllerProvider);
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockProvider)();
    final sent = state.sent;

    final verifying = state.busy && state.stage == ResetStage.enterCode;
    final expired =
        state.codeExpiresAt != null && !now.isBefore(state.codeExpiresAt!);
    final resendLeft = (state.resendAvailableAt ?? now).difference(now);
    final waiting = resendLeft > Duration.zero;
    final problem =
        state.problem ?? (expired ? ResetProblem.codeExpired : null);
    final complete = _code.text.length == ResetCodeScreen.codeLength;

    final note = problem != null
        ? Text(
            problem.message(strings),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          )
        : state.codeResent
        ? Text(strings.codeResent, style: theme.textTheme.bodySmall)
        : null;

    return StepScaffold(
      step: ResetCodeScreen.step,
      totalSteps: ResetCodeScreen.totalSteps,
      stepLabel: strings.stepOf(
        ResetCodeScreen.step,
        ResetCodeScreen.totalSteps,
      ),
      title: strings.verifyTitle,
      subtitle: strings.resetCodeSent(
        sent?.maskedDestination ?? '',
        sent?.channel == ResetChannel.whatsApp ? 'whatsApp' : 'email',
      ),
      backLabel: strings.backLabel,
      onBack: () {
        _controller.restart();
        widget.onBack();
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CodeInput(
            controller: _code,
            focusNode: _focus,
            semanticLabel: strings.codeFieldLabel,
            hasError: problem != null,
            onChanged: (value) {
              if (value.isNotEmpty) _controller.clearProblem();
              setState(() {});
            },
            onCompleted: (_) => _verify(),
          ),
          // Errors and the "new code sent" note share one line under the
          // boxes, so the layout does not jump.
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.small),
            child: Semantics(
              liveRegion: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 18,
                ),
                child: note ?? const SizedBox.shrink(),
              ),
            ),
          ),
          PasteCodeButton(
            label: strings.pasteCode,
            enabled: !verifying && !expired,
            onPasted: _pasted,
            onNothingToPaste: _nothingToPaste,
          ),
        ],
      ),
      action: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WeCanButton(
            label: strings.verifyAction,
            kind: WeCanButtonKind.dark,
            loading: verifying,
            onPressed: complete && !expired && !state.resending
                ? _verify
                : null,
          ),
          const SizedBox(height: AppSpacing.small),
          WeCanButton(
            label: waiting
                ? strings.resendIn(_clock(resendLeft))
                : strings.resendCode,
            kind: WeCanButtonKind.text,
            loading: state.resending,
            onPressed: !waiting && !verifying ? _controller.resend : null,
          ),
        ],
      ),
    );
  }
}
