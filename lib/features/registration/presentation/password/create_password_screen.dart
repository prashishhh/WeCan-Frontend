import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/presentation/password/create_password_controller.dart';
import 'package:we_can/features/registration/presentation/password/widgets/account_terms.dart';
import 'package:we_can/features/registration/presentation/password/widgets/opt_in_check.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

/// The last step of sign-up: sets the password, records the agreements and
/// creates the account.
///
/// The password must be 15–128 characters; a few words together work well.
/// The server also refuses common passwords. The line above Create account
/// links the Terms of Service and Privacy Policy that the tap accepts, and
/// marketing email is an opt-in that starts off.
///
/// A sign-up that started with Apple or Google has no password, so the
/// field is left out and the person only confirms.
class CreatePasswordScreen extends ConsumerStatefulWidget {
  const CreatePasswordScreen({
    required this.onBack,
    required this.onCreated,
    required this.onDetour,
    super.key,
  });

  final VoidCallback onBack;

  /// Called once the account exists, with how the sign-up began, so signing
  /// in can be prefilled or go straight to Apple or Google.
  final void Function(SignUpOrigin origin) onCreated;

  /// Called when sign-up must go elsewhere, such as after the token expired.
  final void Function(RegistrationDetour detour) onDetour;

  static const step = 3;
  static const totalSteps = 3;

  @override
  ConsumerState<CreatePasswordScreen> createState() =>
      _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends ConsumerState<CreatePasswordScreen> {
  final _password = TextEditingController();
  var _obscured = true;

  /// Fixed for the life of the step: a sign-up never changes its origin.
  late final _needsPassword = !ref.read(signUpOriginProvider).withProvider;

  CreatePasswordController get _controller =>
      ref.read(createPasswordControllerProvider.notifier);

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _create() {
    FocusScope.of(context).unfocus();
    _controller.create(password: _needsPassword ? _password.text : null);
  }

  void _onState(CreatePasswordState? previous, CreatePasswordState next) {
    if (next.created && previous?.created != true) {
      _password.clear();
      widget.onCreated(ref.read(signUpOriginProvider));
    }
    if (next.detour case final detour? when previous?.detour == null) {
      widget.onDetour(detour);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(createPasswordControllerProvider, _onState);
    final state = ref.watch(createPasswordControllerProvider);
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final longEnough = PasswordRules.hasValidLength(_password.text);

    final problem = switch (state.problem) {
      CreatePasswordProblem.length => strings.passwordLength,
      CreatePasswordProblem.tooCommon => strings.passwordTooCommon,
      CreatePasswordProblem.agreementsChanged => strings.agreementsOutdated,
      CreatePasswordProblem.agreementsUnavailable =>
        strings.agreementsUnavailable,
      CreatePasswordProblem.tooManyRequests => strings.tooManyAttempts,
      CreatePasswordProblem.connection => strings.connectionProblem,
      null => null,
    };
    final config = ref.watch(appConfigProvider);
    final ruleColor = longEnough
        ? AppStatusColors.of(context).success
        : scheme.onSurfaceVariant;

    return StepScaffold(
      step: CreatePasswordScreen.step,
      totalSteps: CreatePasswordScreen.totalSteps,
      stepLabel: strings.stepOf(
        CreatePasswordScreen.step,
        CreatePasswordScreen.totalSteps,
      ),
      title: _needsPassword
          ? strings.passwordTitle
          : strings.createAccountTitle,
      subtitle: _needsPassword ? strings.passwordBody : strings.noPasswordBody,
      backLabel: strings.backLabel,
      onBack: widget.onBack,
      body: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_needsPassword) ...[
              Text(strings.passwordLabel, style: theme.textTheme.labelMedium),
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
                onSubmitted: (_) => _create(),
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            Semantics(
              liveRegion: true,
              child: problem != null
                  ? Text(
                      problem,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    )
                  : !_needsPassword
                  ? const SizedBox.shrink()
                  : Row(
                      children: [
                        Icon(
                          longEnough
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 14,
                          color: ruleColor,
                        ),
                        const SizedBox(width: AppSpacing.small - 2),
                        Text(
                          strings.passwordRule(PasswordRules.minLength),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: ruleColor,
                          ),
                        ),
                      ],
                    ),
            ),
            if (state.offersMarketing) ...[
              const SizedBox(height: AppSpacing.large),
              OptInCheck(
                label: strings.agreeMarketing,
                checked: state.marketing,
                onChanged: _controller.toggleMarketing,
              ),
            ],
          ],
        ),
      ),
      action: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountTerms(
            termsUrl:
                state.document(DocumentType.terms)?.url ??
                config.termsOfServiceUrl,
            privacyUrl:
                state.document(DocumentType.privacy)?.url ??
                config.privacyPolicyUrl,
          ),
          const SizedBox(height: AppSpacing.medium),
          WeCanButton(
            label: strings.createAccount,
            kind: WeCanButtonKind.dark,
            loading: state.creating,
            onPressed: longEnough || !_needsPassword ? _create : null,
          ),
        ],
      ),
    );
  }
}
