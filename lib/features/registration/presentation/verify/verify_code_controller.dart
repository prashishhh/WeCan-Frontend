import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';
import 'package:we_can/features/registration/presentation/registration_problem.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the Verify code state for one sign-up, starting from the code
/// Get started sent.
final verifyCodeControllerProvider = NotifierProvider.autoDispose
    .family<VerifyCodeController, VerifyCodeState, CodeDelivery>(
      VerifyCodeController.new,
    );

/// Where verification led, for the screen to act on once.
sealed class VerifyCodeOutcome {
  const VerifyCodeOutcome();
}

/// The code was right; continue with [result].
final class VerifyCodeSucceeded extends VerifyCodeOutcome {
  const VerifyCodeSucceeded(this.result);
  final CodeVerification result;
}

/// The sign-up ran out of time on the server; start again.
final class VerifyCodeRegistrationExpired extends VerifyCodeOutcome {
  const VerifyCodeRegistrationExpired();
}

/// Everything the Verify code screen shows. Times are deadlines, so the
/// countdowns stay right after the app was in the background.
final class VerifyCodeState {
  const VerifyCodeState({
    required this.delivery,
    required this.codeExpiresAt,
    required this.resendAvailableAt,
    this.verifyBlockedUntil,
    this.verifying = false,
    this.resending = false,
    this.problem,
    this.codeResent = false,
    this.clearCount = 0,
    this.outcome,
  });

  final CodeDelivery delivery;
  final DateTime codeExpiresAt;
  final DateTime resendAvailableAt;

  /// Set after "too many attempts" on verify, from Retry-After.
  final DateTime? verifyBlockedUntil;
  final bool verifying;
  final bool resending;
  final RegistrationProblem? problem;

  /// True right after a new code was sent, to confirm it.
  final bool codeResent;

  /// Goes up each time the entered digits must be cleared.
  final int clearCount;
  final VerifyCodeOutcome? outcome;

  bool get accountExists => switch (outcome) {
    VerifyCodeSucceeded(result: AccountAlreadyExists()) => true,
    _ => false,
  };

  VerifyCodeState copyWith({
    CodeDelivery? delivery,
    DateTime? codeExpiresAt,
    DateTime? resendAvailableAt,
    DateTime? verifyBlockedUntil,
    bool? verifying,
    bool? resending,
    RegistrationProblem? problem,
    bool clearProblem = false,
    bool? codeResent,
    int? clearCount,
    VerifyCodeOutcome? outcome,
  }) => VerifyCodeState(
    delivery: delivery ?? this.delivery,
    codeExpiresAt: codeExpiresAt ?? this.codeExpiresAt,
    resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
    verifyBlockedUntil: verifyBlockedUntil ?? this.verifyBlockedUntil,
    verifying: verifying ?? this.verifying,
    resending: resending ?? this.resending,
    problem: clearProblem ? null : problem ?? this.problem,
    codeResent: codeResent ?? this.codeResent,
    clearCount: clearCount ?? this.clearCount,
    outcome: outcome ?? this.outcome,
  );
}

/// Checks the code and asks for new ones.
///
/// The code itself is passed straight to the repository and never kept in
/// state or logged.
final class VerifyCodeController extends Notifier<VerifyCodeState> {
  VerifyCodeController(this._first);

  final CodeDelivery _first;

  /// The number of digits in a code.
  static const codeLength = 6;

  DateTime _now() => ref.read(clockProvider)();

  @override
  VerifyCodeState build() {
    final now = _now();
    return VerifyCodeState(
      delivery: _first,
      codeExpiresAt: now.add(_first.codeLifetime),
      resendAvailableAt: now.add(_first.resendAfter),
    );
  }

  /// Checks [code] when it has six digits and nothing else is running.
  Future<void> verify(String code) async {
    if (code.length != codeLength || state.verifying || state.resending) {
      return;
    }
    final now = _now();
    final blocked = state.verifyBlockedUntil;
    if (blocked != null && now.isBefore(blocked)) {
      state = state.copyWith(problem: RegistrationProblem.tooManyAttempts);
      return;
    }
    if (!now.isBefore(state.codeExpiresAt)) {
      state = state.copyWith(problem: RegistrationProblem.codeExpired);
      return;
    }
    state = state.copyWith(
      verifying: true,
      clearProblem: true,
      codeResent: false,
    );
    try {
      final result = await ref
          .read(registrationRepositoryProvider)
          .verifyCode(
            registrationId: state.delivery.registrationId,
            code: code,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        verifying: false,
        outcome: VerifyCodeSucceeded(result),
      );
    } on AppException catch (error) {
      if (!ref.mounted) return;
      final problem = RegistrationProblem.forVerify(error);
      state = state.copyWith(
        verifying: false,
        problem: problem,
        verifyBlockedUntil: problem == RegistrationProblem.tooManyAttempts
            ? _now().add(error.retryAfter ?? Duration.zero)
            : null,
        clearCount: problem == RegistrationProblem.wrongCode
            ? state.clearCount + 1
            : null,
      );
    }
  }

  /// Asks for a new code once the wait is over.
  Future<void> resend() async {
    if (state.resending ||
        state.verifying ||
        _now().isBefore(state.resendAvailableAt)) {
      return;
    }
    state = state.copyWith(
      resending: true,
      clearProblem: true,
      codeResent: false,
    );
    try {
      final delivery = await ref
          .read(registrationRepositoryProvider)
          .resendCode(
            registrationId: state.delivery.registrationId,
            idempotencyKey: newIdempotencyKey(),
          );
      if (!ref.mounted) return;
      final now = _now();
      state = VerifyCodeState(
        delivery: delivery,
        codeExpiresAt: now.add(delivery.codeLifetime),
        resendAvailableAt: now.add(delivery.resendAfter),
        codeResent: true,
        clearCount: state.clearCount + 1,
      );
    } on AppException catch (error) {
      if (!ref.mounted) return;
      if (error.code == 'registration_expired') {
        state = state.copyWith(
          resending: false,
          outcome: const VerifyCodeRegistrationExpired(),
        );
        return;
      }
      final problem = RegistrationProblem.forSend(error);
      state = state.copyWith(
        resending: false,
        problem: problem == RegistrationProblem.invalidDestination
            ? RegistrationProblem.connection
            : problem,
        resendAvailableAt: problem == RegistrationProblem.tooManyAttempts
            ? _now().add(error.retryAfter ?? const Duration(seconds: 30))
            : null,
      );
    }
  }

  /// Hides the last problem once the person edits the code.
  void clearProblem() {
    if (state.problem != null &&
        state.problem != RegistrationProblem.tooManyAttempts) {
      state = state.copyWith(clearProblem: true);
    }
  }
}
