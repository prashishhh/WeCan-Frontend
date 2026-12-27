import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/sign_up_review.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the state of a review, starting from the status the server sent.
final signUpReviewControllerProvider = NotifierProvider.autoDispose
    .family<SignUpReviewController, SignUpReviewState, SignUpReviewStatus>(
      SignUpReviewController.new,
    );

/// Why asking the team failed.
enum SignUpReviewProblem {
  /// Too many requests.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

/// Where asking led when the screen has to close.
enum SignUpReviewOutcome {
  /// Nothing holds the sign-up back any more; create the account again.
  notNeeded,

  /// The registration token expired; verify again.
  sessionExpired,
}

final class SignUpReviewState {
  const SignUpReviewState({
    required this.status,
    this.sending = false,
    this.problem,
    this.outcome,
  });

  final SignUpReviewStatus status;
  final bool sending;
  final SignUpReviewProblem? problem;
  final SignUpReviewOutcome? outcome;
}

/// Sends the person's explanation to the team. The text goes straight to
/// the repository and is never kept in state or logged.
final class SignUpReviewController extends Notifier<SignUpReviewState> {
  SignUpReviewController(this.initial);

  final SignUpReviewStatus initial;

  @override
  SignUpReviewState build() => SignUpReviewState(status: initial);

  Future<void> send(String explanation) async {
    final text = explanation.trim();
    if (state.sending || text.isEmpty) return;
    state = SignUpReviewState(status: state.status, sending: true);
    try {
      await ref.read(registrationRepositoryProvider).requestReview(text);
      if (!ref.mounted) return;
      state = const SignUpReviewState(status: SignUpReviewStatus.waiting);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = switch (error) {
        AppException(failure: AppFailure.unauthorized) => SignUpReviewState(
          status: state.status,
          outcome: SignUpReviewOutcome.sessionExpired,
        ),
        AppException(code: 'review_not_needed') => SignUpReviewState(
          status: state.status,
          outcome: SignUpReviewOutcome.notNeeded,
        ),
        AppException(code: 'review_refused') => const SignUpReviewState(
          status: SignUpReviewStatus.refused,
        ),
        AppException(failure: AppFailure.rateLimited) => SignUpReviewState(
          status: state.status,
          problem: SignUpReviewProblem.tooManyRequests,
        ),
        _ => SignUpReviewState(
          status: state.status,
          problem: SignUpReviewProblem.connection,
        ),
      };
    }
  }
}
