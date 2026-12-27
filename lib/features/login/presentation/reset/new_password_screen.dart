import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/login/presentation/reset/password_reset_controller.dart';
import 'package:we_can/features/login/presentation/reset/password_strength.dart';
import 'package:we_can/features/login/presentation/reset/reset_problem_text.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';

/// Step 3 of a password reset: sets the new password.
///
/// The rules are the sign-up ones, 15 to 128 characters, and a hint under
/// the field shows how strong the password is. Once it has changed, the
/// screen says that every device was signed out, then [onPasswordChanged]
/// opens signing in. A reset that expired returns to step 1 through
/// [onResetExpired].
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({
    required this.onBack,
    required this.onPasswordChanged,
    required this.onResetExpired,
    super.key,
  });

  final VoidCallback onBack;

  /// Called with the email address or number the reset used, to prefill
  /// signing in.
  final void Function(String? loginHint) onPasswordChanged;
  final VoidCallback onResetExpired;

  static const step = 3;
  static const totalSteps = 3;

  /// How long "Password changed" stays before signing in opens.
  static const doneHold = Duration(milliseconds: 1800);

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();
  var _obscured = true;
  Timer? _done;

  PasswordResetController get _controller =>
      ref.read(passwordResetControllerProvider.notifier);

  @override
  void dispose() {
    _done?.cancel();
    _password.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    _controller.setPassword(_password.text);
  }

  void _signIn() {
    _done?.cancel();
    widget.onPasswordChanged(ref.read(passwordResetControllerProvider).login);
  }

  void _onState(PasswordResetState? previous, PasswordResetState next) {
    if (next.stage == ResetStage.passwordChanged &&
        previous?.stage != ResetStage.passwordChanged) {
      _password.clear();
      _done = Timer(NewPasswordScreen.doneHold, _signIn);
    }
    if (next.problem == ResetProblem.resetExpired &&
        previous?.problem != ResetProblem.resetExpired) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).resetExpired)),
      );
      _controller.restart();
      widget.onResetExpired();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(passwordResetControllerProvider, _onState);
    final state = ref.watch(passwordResetControllerProvider);
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (state.stage == ResetStage.passwordChanged) {
      return _PasswordChanged(onSignIn: _signIn);
    }

    final strength = PasswordStrength.of(_password.text);
    final longEnough = strength != PasswordStrength.tooShort;
    final problem = state.problem == ResetProblem.resetExpired
        ? null
        : state.problem?.message(strings);
    final hintColor = longEnough
        ? AppStatusColors.of(context).success
        : scheme.onSurfaceVariant;

    return StepScaffold(
      step: NewPasswordScreen.step,
      totalSteps: NewPasswordScreen.totalSteps,
      stepLabel: strings.stepOf(
        NewPasswordScreen.step,
        NewPasswordScreen.totalSteps,
      ),
      title: strings.newPasswordTitle,
      subtitle: strings.newPasswordBody,
      backLabel: strings.backLabel,
      onBack: () {
        _controller.restart();
        widget.onBack();
      },
      body: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.newPasswordLabel, style: theme.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.small),
            TextField(
              controller: _password,
              autofocus: true,
              obscureText: _obscured,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              inputFormatters: [
                LengthLimitingTextInputFormatter(PasswordRules.maxLength),
              ],
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                fillColor: scheme.surfaceContainerLowest,
                error: problem == null ? null : const SizedBox.shrink(),
                suffixIcon: IconButton(
                  tooltip: _obscured
                      ? strings.showPassword
                      : strings.hidePassword,
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscured = !_obscured),
                ),
              ),
              onChanged: (_) {
                _controller.clearProblem();
                setState(() {});
              },
              onSubmitted: (_) {
                if (longEnough) _save();
              },
            ),
            const SizedBox(height: AppSpacing.small),
            Semantics(
              liveRegion: true,
              child: problem != null
                  ? Text(
                      problem,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    )
                  : Row(
                      children: [
                        Icon(
                          longEnough
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 14,
                          color: hintColor,
                        ),
                        const SizedBox(width: AppSpacing.small - 2),
                        Expanded(
                          child: Text(
                            switch (strength) {
                              PasswordStrength.tooShort => strings.passwordRule(
                                PasswordRules.minLength,
                              ),
                              PasswordStrength.good => strings.passwordGood,
                              PasswordStrength.strong => strings.passwordStrong,
                            },
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: hintColor,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      action: WeCanButton(
        label: strings.changePassword,
        kind: WeCanButtonKind.dark,
        loading: state.busy,
        onPressed: longEnough ? _save : null,
      ),
    );
  }
}

/// Says the password changed and every device was signed out, just before
/// signing in opens.
class _PasswordChanged extends StatelessWidget {
  const _PasswordChanged({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainer,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenEdge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.check_circle_rounded,
                size: 56,
                color: AppStatusColors.of(context).success,
              ),
              const SizedBox(height: AppSpacing.large),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  strings.passwordChangedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                strings.passwordChangedBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              WeCanButton(
                label: strings.signIn,
                kind: WeCanButtonKind.dark,
                onPressed: onSignIn,
              ),
              const SizedBox(height: AppSpacing.medium),
            ],
          ),
        ),
      ),
    );
  }
}
