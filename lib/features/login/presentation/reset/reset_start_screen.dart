import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/login/presentation/reset/password_reset_controller.dart';
import 'package:we_can/features/login/presentation/reset/reset_login.dart';
import 'package:we_can/features/login/presentation/reset/reset_problem_text.dart';

/// Step 1 of a password reset: asks for the account's email address or
/// phone number and sends a code there.
///
/// [loginHint] prefills the field, from what was typed on the sign-in
/// page. The next screen opens through [onCodeSent].
class ResetStartScreen extends ConsumerStatefulWidget {
  const ResetStartScreen({
    required this.onBack,
    required this.onCodeSent,
    this.loginHint,
    super.key,
  });

  final String? loginHint;
  final VoidCallback onBack;
  final VoidCallback onCodeSent;

  static const step = 1;
  static const totalSteps = 3;

  @override
  ConsumerState<ResetStartScreen> createState() => _ResetStartScreenState();
}

class _ResetStartScreenState extends ConsumerState<ResetStartScreen> {
  late final _login = TextEditingController(text: widget.loginHint?.trim());

  PasswordResetController get _controller =>
      ref.read(passwordResetControllerProvider.notifier);

  @override
  void dispose() {
    _login.dispose();
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    _controller.start(resetLogin(_login.text));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(passwordResetControllerProvider, (previous, next) {
      if (next.stage == ResetStage.enterCode &&
          previous?.stage == ResetStage.enterLogin) {
        widget.onCodeSent();
      }
    });
    final state = ref.watch(passwordResetControllerProvider);
    final strings = AppLocalizations.of(context);
    final onFirstScreen = state.stage == ResetStage.enterLogin;

    return StepScaffold(
      step: ResetStartScreen.step,
      totalSteps: ResetStartScreen.totalSteps,
      stepLabel: strings.stepOf(
        ResetStartScreen.step,
        ResetStartScreen.totalSteps,
      ),
      title: strings.resetTitle,
      subtitle: strings.resetBody,
      backLabel: strings.backLabel,
      onBack: widget.onBack,
      body: AutofillGroup(
        child: WeCanTextField(
          label: strings.resetLoginLabel,
          controller: _login,
          hint: strings.resetLoginHint,
          error: onFirstScreen ? state.problem?.message(strings) : null,
          autocorrect: false,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.username],
          onChanged: (_) => _controller.clearProblem(),
          onSubmitted: (_) => _send(),
        ),
      ),
      action: ListenableBuilder(
        listenable: _login,
        builder: (context, _) => WeCanButton(
          label: strings.sendCode,
          kind: WeCanButtonKind.dark,
          loading: state.busy && onFirstScreen,
          onPressed: _login.text.trim().isEmpty ? null : _send,
        ),
      ),
    );
  }
}
