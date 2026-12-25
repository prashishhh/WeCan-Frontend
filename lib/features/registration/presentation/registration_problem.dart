import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// The problems the sign-up screens explain to people. Each maps to one
/// friendly message; raw server text is never shown.
enum RegistrationProblem {
  /// The number or email was refused when sending a code.
  invalidDestination,

  /// The code was wrong, already used or too old.
  wrongCode,

  /// The code's time ran out before it was entered.
  codeExpired,

  /// Too many attempts; the server asked to wait.
  tooManyAttempts,

  /// The code could not be sent right now.
  sendUnavailable,

  /// No connection, a timeout or a server failure.
  connection;

  /// Chooses the problem for a failed send (start or resend).
  static RegistrationProblem forSend(Object error) => switch (error) {
    AppException(failure: AppFailure.rateLimited) => tooManyAttempts,
    AppException(failure: AppFailure.validation) => invalidDestination,
    AppException(statusCode: 503) => sendUnavailable,
    _ => connection,
  };

  /// Chooses the problem for a failed code check.
  static RegistrationProblem forVerify(Object error) => switch (error) {
    AppException(failure: AppFailure.rateLimited) => tooManyAttempts,
    AppException(code: 'invalid_or_expired_code') => wrongCode,
    AppException(failure: AppFailure.validation) => wrongCode,
    _ => connection,
  };

  String message(AppLocalizations strings) => switch (this) {
    invalidDestination => strings.sendCodeInvalid,
    wrongCode => strings.codeWrong,
    codeExpired => strings.codeExpired,
    tooManyAttempts => strings.tooManyAttempts,
    sendUnavailable => strings.sendCodeUnavailable,
    connection => strings.connectionProblem,
  };
}
