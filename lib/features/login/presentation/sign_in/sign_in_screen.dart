import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/feedback/failure_view.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_args.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_controller.dart';
import 'package:we_can/features/login/presentation/sign_in/widgets/welcome_view.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';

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
    required this.onSignUpNeeded,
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

  /// Called when a new person used Apple or Google on the page, to
  /// continue with sign-up.
  final void Function(ProviderHandoff handoff) onSignUpNeeded;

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
      if (next.handoff case final handoff?) onSignUpNeeded(handoff);
    });
    final state = ref.watch(provider);
    final strings = AppLocalizations.of(context);

    return switch (state.phase) {
      SignInPhase.signingIn ||
      SignInPhase.cancelled ||
      SignInPhase.resetRequested ||
      SignInPhase.signUpNeeded => const SizedBox.shrink(),
      SignInPhase.welcome ||
      SignInPhase.done => WelcomeView(firstTime: args.firstTime),
      SignInPhase.failed => FailureView(
        title: strings.signInFailedTitle,
        message: state.problem == SignInProblem.tooManyRequests
            ? strings.tooManyAttempts
            : strings.connectionProblem,
        retryLabel: strings.tryAgain,
        onRetry: ref.read(provider.notifier).start,
        backLabel: strings.backLabel,
        onBack: onCancelled,
      ),
    };
  }
}
