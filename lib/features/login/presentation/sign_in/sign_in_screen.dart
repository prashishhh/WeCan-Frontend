import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_args.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_controller.dart';
import 'package:we_can/features/login/presentation/sign_in/widgets/welcome_view.dart';

/// Signs the person in on the backend's page, then welcomes them.
///
/// While the page is open this screen draws nothing, so the screen that
/// opened it stays visible under the browser sheet; the route must be
/// non-opaque for that. Closing the sheet returns there through
/// [onCancelled].
class SignInScreen extends ConsumerWidget {
  const SignInScreen({
    required this.args,
    required this.onCancelled,
    required this.onSignedIn,
    required this.onForgotPassword,
    super.key,
  });

  final SignInArgs args;

  /// Called when the page was closed without signing in.
  final VoidCallback onCancelled;

  /// Called after the welcome, to open home.
  final VoidCallback onSignedIn;

  /// Called when "Forgot password?" was tapped on the page, with what had
  /// been typed there.
  final void Function(String? loginHint) onForgotPassword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = signInControllerProvider(args);
    ref.listen(provider, (previous, next) {
      if (previous?.phase == next.phase) return;
      if (next.phase == SignInPhase.cancelled) onCancelled();
      if (next.phase == SignInPhase.done) onSignedIn();
      if (next.phase == SignInPhase.resetRequested) {
        onForgotPassword(next.loginHint);
      }
    });
    final state = ref.watch(provider);

    return switch (state.phase) {
      SignInPhase.signingIn ||
      SignInPhase.cancelled ||
      SignInPhase.resetRequested => const SizedBox.shrink(),
      SignInPhase.welcome ||
      SignInPhase.done => WelcomeView(firstTime: args.firstTime),
      SignInPhase.failed => _Failure(
        problem: state.problem,
        onRetry: ref.read(provider.notifier).start,
        onBack: onCancelled,
      ),
    };
  }
}

/// Explains why signing in failed, with a retry and a way back.
class _Failure extends StatelessWidget {
  const _Failure({
    required this.problem,
    required this.onRetry,
    required this.onBack,
  });

  final SignInProblem? problem;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenEdge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                strings.signInFailedTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                problem == SignInProblem.tooManyRequests
                    ? strings.tooManyAttempts
                    : strings.connectionProblem,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              WeCanButton(
                label: strings.tryAgain,
                kind: WeCanButtonKind.dark,
                onPressed: onRetry,
              ),
              const SizedBox(height: AppSpacing.small),
              WeCanButton(
                label: strings.backLabel,
                kind: WeCanButtonKind.text,
                onPressed: onBack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
