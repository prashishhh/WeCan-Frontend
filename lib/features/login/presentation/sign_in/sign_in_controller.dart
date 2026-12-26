import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/domain/sign_in_cancelled.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/login/presentation/sign_in/sign_in_args.dart';

/// Supplies the state of one sign-in.
final signInControllerProvider = NotifierProvider.autoDispose
    .family<SignInController, SignInState, SignInArgs>(SignInController.new);

enum SignInPhase {
  /// The sign-in page is open.
  signingIn,

  /// Signed in; the welcome screen is showing.
  welcome,

  /// Signing in failed; see [SignInState.problem].
  failed,

  /// The page was closed without signing in.
  cancelled,

  /// The welcome has been shown; home comes next.
  done,
}

/// Why signing in failed.
enum SignInProblem { tooManyRequests, connection }

final class SignInState {
  const SignInState(this.phase, {this.problem});

  final SignInPhase phase;
  final SignInProblem? problem;
}

/// Opens the sign-in page, then holds the welcome screen long enough to be
/// seen before home.
final class SignInController extends Notifier<SignInState> {
  SignInController(this.args);

  final SignInArgs args;

  /// How long the welcome screen stays at least.
  static const welcomeHold = Duration(milliseconds: 2200);

  @override
  SignInState build() {
    Future.microtask(start);
    return const SignInState(SignInPhase.signingIn);
  }

  Future<void> start() async {
    state = const SignInState(SignInPhase.signingIn);
    final repository = ref.read(loginRepositoryProvider);
    try {
      await repository.signIn(loginHint: args.loginHint);
    } on SignInCancelled {
      if (ref.mounted) state = const SignInState(SignInPhase.cancelled);
      return;
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = SignInState(
        SignInPhase.failed,
        problem: error.failure == AppFailure.rateLimited
            ? SignInProblem.tooManyRequests
            : SignInProblem.connection,
      );
      return;
    }
    if (!ref.mounted) return;
    state = const SignInState(SignInPhase.welcome);
    await Future<void>.delayed(welcomeHold);
    if (ref.mounted) state = const SignInState(SignInPhase.done);
  }
}
