import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/presentation/registration_problem.dart';
import 'package:we_can/features/registration/presentation/verify/pasted_code.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_controller.dart';
import 'package:we_can/features/registration/presentation/verify/widgets/code_input.dart';

/// Asks for the six-digit code sent by WhatsApp or email.
///
/// The code is checked as soon as the sixth digit arrives, or with Verify.
/// Navigation is left to the callbacks, so the screen does not know the
/// routes around it.
class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({
    required this.args,
    required this.onVerified,
    required this.onSignIn,
    required this.onChangeDestination,
    required this.onRegistrationExpired,
    super.key,
  });

  final VerifyCodeArgs args;

  /// Called once the code is right, with the step the server named.
  final void Function(CodeVerified result) onVerified;

  /// Called with the number or email when it already has an account.
  final void Function(String loginHint) onSignIn;

  /// Goes back to Get started to use another number or email.
  final VoidCallback onChangeDestination;

  /// Goes back to Get started after the sign-up expired on the server.
  final VoidCallback onRegistrationExpired;

  static const _maxContentWidth = 420.0;

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _ticker;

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

  VerifyCodeController get _controller =>
      ref.read(verifyCodeControllerProvider(widget.args.delivery).notifier);

  void _verify() => _controller.verify(_code.text);

  /// Reads the clipboard once, only because the person asked to, and
  /// submits the code when it holds exactly one.
  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final code = pastedCode(data?.text);
    if (code == null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).noCodeToPaste)),
        );
      return;
    }
    _code.text = code;
    _controller.clearProblem();
    _verify();
  }

  void _onOutcome(VerifyCodeState? previous, VerifyCodeState next) {
    if (previous?.clearCount != next.clearCount) {
      _code.clear();
      _focus.requestFocus();
    }
    if (identical(previous?.outcome, next.outcome)) return;
    switch (next.outcome) {
      case VerifyCodeSucceeded(result: final CodeVerified result):
        _focus.unfocus();
        widget.onVerified(result);
      case VerifyCodeRegistrationExpired():
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).registrationExpired),
          ),
        );
        widget.onRegistrationExpired();
      case VerifyCodeSucceeded(result: AccountAlreadyExists()):
        _focus.unfocus();
      case null:
        break;
    }
  }

  static String _clock(Duration left) {
    final seconds = math.max(0, left.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = verifyCodeControllerProvider(widget.args.delivery);
    ref.listen(provider, _onOutcome);
    final state = ref.watch(provider);
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockProvider)();

    final byEmail = state.delivery.channel == RegistrationChannel.email;
    final expired = !now.isBefore(state.codeExpiresAt);
    final resendLeft = state.resendAvailableAt.difference(now);
    final waiting = resendLeft > Duration.zero;
    final canResend = !waiting && !state.resending && !state.verifying;
    final problem =
        state.problem ?? (expired ? RegistrationProblem.codeExpired : null);
    final complete = _code.text.length == VerifyCodeController.codeLength;

    final note = problem != null
        ? Text(
            problem.message(strings),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          )
        : state.codeResent
        ? Text(strings.codeResent, style: theme.textTheme.bodySmall)
        : null;

    return Scaffold(
      backgroundColor: scheme.surfaceContainer,
      body: GestureDetector(
        onTap: _focus.unfocus,
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: VerifyCodeScreen._maxContentWidth,
              ),
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenEdge,
                  AppSpacing.small,
                  AppSpacing.screenEdge,
                  AppSpacing.large,
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      // Lines the arrow up with the text below.
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        alignment: Alignment.centerLeft,
                      ),
                      tooltip: strings.backLabel,
                      icon: const Icon(Icons.arrow_back),
                      onPressed: widget.onChangeDestination,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Semantics(
                    header: true,
                    child: Text(
                      strings.verifyTitle,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    strings.verifyBody(
                      state.delivery.maskedDestination,
                      byEmail ? 'email' : 'whatsApp',
                    ),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.extraLarge),
                  CodeInput(
                    controller: _code,
                    focusNode: _focus,
                    semanticLabel: strings.codeFieldLabel,
                    hasError: problem != null,
                    enabled: !state.accountExists,
                    onChanged: (value) {
                      if (value.isNotEmpty) _controller.clearProblem();
                    },
                    onCompleted: (_) => _verify(),
                  ),
                  // Errors and the "new code sent" note share one line
                  // under the boxes, so the layout does not jump.
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.small),
                    child: Semantics(
                      liveRegion: true,
                      child: ConstrainedBox(
                        // One line of small text is always reserved.
                        constraints: const BoxConstraints(
                          minWidth: double.infinity,
                          minHeight: 18,
                        ),
                        child: note ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  if (!state.accountExists)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: state.verifying || expired
                            ? null
                            : _pasteCode,
                        icon: const Icon(Icons.content_paste_rounded, size: 18),
                        label: Text(strings.pasteCode),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, AppSpacing.minTapTarget),
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.medium),
                  if (state.accountExists)
                    _AccountExists(
                      onSignIn: () => widget.onSignIn(widget.args.destination),
                    )
                  else
                    WeCanButton(
                      label: strings.verifyAction,
                      kind: WeCanButtonKind.dark,
                      loading: state.verifying,
                      onPressed: complete && !expired && !state.resending
                          ? _verify
                          : null,
                    ),
                  const SizedBox(height: AppSpacing.small),
                  if (!state.accountExists)
                    WeCanButton(
                      label: waiting
                          ? strings.resendIn(_clock(resendLeft))
                          : strings.resendCode,
                      kind: WeCanButtonKind.text,
                      loading: state.resending,
                      onPressed: canResend || state.resending
                          ? _controller.resend
                          : null,
                    ),
                  WeCanButton(
                    label: byEmail ? strings.changeEmail : strings.changeNumber,
                    kind: WeCanButtonKind.text,
                    onPressed: widget.onChangeDestination,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of Verify when the number or email already has an
/// account.
class _AccountExists extends StatelessWidget {
  const _AccountExists({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.accountExistsTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.extraSmall),
        Text(
          strings.accountExistsBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        WeCanButton(
          label: strings.signIn,
          kind: WeCanButtonKind.dark,
          onPressed: onSignIn,
        ),
      ],
    );
  }
}
