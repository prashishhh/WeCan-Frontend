import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';

/// Supplies the state of one password reset, shared by its three screens.
/// It ends, and the reset token is dropped, when the person leaves them.
final passwordResetControllerProvider =
    NotifierProvider.autoDispose<PasswordResetController, PasswordResetState>(
      PasswordResetController.new,
    );

/// Where the reset is.
enum ResetStage {
  /// Asking for the email address or number.
  enterLogin,

  /// A code was sent; asking for it.
  enterCode,

  /// The code was right; asking for the new password.
  choosePassword,

  /// The password changed; every session of the account has ended.
  passwordChanged,
}

/// Why the last step failed, each with its own message.
enum ResetProblem {
  invalidLogin,
  deliveryUnavailable,
  wrongCode,
  codeExpired,
  passwordLength,
  passwordTooCommon,
  resetExpired,
  tooManyRequests,
  connection,
}

final class PasswordResetState {
  const PasswordResetState({
    this.stage = ResetStage.enterLogin,
    this.login,
    this.sent,
    this.codeExpiresAt,
    this.resendAvailableAt,
    this.waitUntil,
    this.busy = false,
    this.resending = false,
    this.codeResent = false,
    this.problem,
    this.clearCount = 0,
  });

  final ResetStage stage;

  /// The email address or number the codes go to, as the API takes it.
  final String? login;
  final ResetCodeSent? sent;
  final DateTime? codeExpiresAt;
  final DateTime? resendAvailableAt;

  /// Until when the server asked not to try again, after too many tries.
  final DateTime? waitUntil;
  final bool busy;
  final bool resending;
  final bool codeResent;
  final ResetProblem? problem;

  /// Grows each time the code boxes should be emptied.
  final int clearCount;

  PasswordResetState copyWith({
    ResetStage? stage,
    String? login,
    ResetCodeSent? sent,
    DateTime? codeExpiresAt,
    DateTime? resendAvailableAt,
    DateTime? waitUntil,
    bool? busy,
    bool? resending,
    bool? codeResent,
    ResetProblem? problem,
    bool clearProblem = false,
    int? clearCount,
  }) => PasswordResetState(
    stage: stage ?? this.stage,
    login: login ?? this.login,
    sent: sent ?? this.sent,
    codeExpiresAt: codeExpiresAt ?? this.codeExpiresAt,
    resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
    waitUntil: waitUntil ?? this.waitUntil,
    busy: busy ?? this.busy,
    resending: resending ?? this.resending,
    codeResent: codeResent ?? this.codeResent,
    problem: clearProblem ? null : problem ?? this.problem,
    clearCount: clearCount ?? this.clearCount,
  );
}

/// Runs a password reset: send the code, check it, set the new password.
///
/// The code and password pass straight to the repository and are never
/// kept here or logged.
final class PasswordResetController extends Notifier<PasswordResetState> {
  @override
  PasswordResetState build() {
    final repository = ref.read(passwordResetRepositoryProvider);
    ref.onDispose(repository.forget);
    return const PasswordResetState();
  }

  DateTime get _now => ref.read(clockProvider)();

  void clearProblem() {
    if (state.problem != null) state = state.copyWith(clearProblem: true);
  }

  /// Sends a code to [login], already checked by `resetLogin`. A null
  /// [login] reports what was typed as unusable.
  Future<void> start(String? login) async {
    if (state.busy) return;
    if (login == null) {
      state = state.copyWith(problem: ResetProblem.invalidLogin);
      return;
    }
    state = state.copyWith(busy: true, clearProblem: true);
    try {
      final sent = await ref.read(passwordResetRepositoryProvider).start(login);
      if (!ref.mounted) return;
      state = _withCode(
        state.copyWith(login: login),
        sent,
      ).copyWith(stage: ResetStage.enterCode, busy: false, codeResent: false);
    } on AppException catch (error) {
      if (ref.mounted) state = _failed(error, busy: false);
    }
  }

  /// Sends a new code to the same email address or number; the earlier
  /// code stops working.
  Future<void> resend() async {
    final login = state.login;
    if (login == null || state.resending || state.busy) return;
    state = state.copyWith(resending: true, clearProblem: true);
    try {
      final sent = await ref.read(passwordResetRepositoryProvider).start(login);
      if (!ref.mounted) return;
      state = _withCode(state, sent).copyWith(
        resending: false,
        codeResent: true,
        clearCount: state.clearCount + 1,
      );
    } on AppException catch (error) {
      if (ref.mounted) state = _failed(error, resending: false);
    }
  }

  /// Checks the six-digit [code].
  Future<void> verify(String code) async {
    final sent = state.sent;
    if (sent == null || state.busy || code.length != 6) return;
    if (!_now.isBefore(state.codeExpiresAt ?? _now)) {
      state = state.copyWith(problem: ResetProblem.codeExpired);
      return;
    }
    state = state.copyWith(busy: true, clearProblem: true);
    try {
      await ref
          .read(passwordResetRepositoryProvider)
          .verifyCode(resetId: sent.resetId, code: code);
      if (!ref.mounted) return;
      state = state.copyWith(stage: ResetStage.choosePassword, busy: false);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = _failed(
        error,
        busy: false,
      ).copyWith(clearCount: state.clearCount + 1);
    }
  }

  /// Sets [password] as the account's new password.
  Future<void> setPassword(String password) async {
    if (state.busy) return;
    state = state.copyWith(busy: true, clearProblem: true);
    try {
      await ref.read(passwordResetRepositoryProvider).setPassword(password);
      if (!ref.mounted) return;
      state = state.copyWith(stage: ResetStage.passwordChanged, busy: false);
    } on AppException catch (error) {
      if (ref.mounted) state = _failed(error, busy: false);
    }
  }

  /// Back to the first screen after the reset expired, keeping what was
  /// typed there.
  void restart() {
    ref.read(passwordResetRepositoryProvider).forget();
    state = PasswordResetState(login: state.login);
  }

  PasswordResetState _withCode(PasswordResetState from, ResetCodeSent sent) {
    final now = _now;
    return from.copyWith(
      sent: sent,
      codeExpiresAt: now.add(sent.codeLifetime),
      resendAvailableAt: now.add(sent.resendAfter),
    );
  }

  PasswordResetState _failed(
    AppException error, {
    bool? busy,
    bool? resending,
  }) {
    final problem = switch (error.code) {
      'delivery_unavailable' => ResetProblem.deliveryUnavailable,
      'invalid_or_expired_code' => ResetProblem.wrongCode,
      'password_too_short' ||
      'password_too_long' => ResetProblem.passwordLength,
      'password_blocked' => ResetProblem.passwordTooCommon,
      'invalid_or_expired_reset_token' => ResetProblem.resetExpired,
      _ when error.failure == AppFailure.rateLimited =>
        ResetProblem.tooManyRequests,
      _
          when error.failure == AppFailure.validation &&
              state.stage == ResetStage.enterLogin =>
        ResetProblem.invalidLogin,
      _ => ResetProblem.connection,
    };
    final wait = error.retryAfter;
    return state.copyWith(
      busy: busy,
      resending: resending,
      problem: problem,
      waitUntil: problem == ResetProblem.tooManyRequests && wait != null
          ? _now.add(wait)
          : null,
    );
  }
}
