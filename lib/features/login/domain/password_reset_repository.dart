import 'package:we_can/features/login/domain/reset_code_sent.dart';

/// Resets a forgotten password in three calls: send a code to the
/// account's own email or WhatsApp, check the code, then set the new
/// password. All three are anonymous.
///
/// The one-use reset token that the code check earns stays inside the
/// implementation, in memory only, and is never logged. A new password
/// ends every session of the account, so the person then signs in again.
///
/// Failures are thrown as `AppException`, with the backend's error code
/// such as `invalid_or_expired_code` or `password_blocked`.
abstract interface class PasswordResetRepository {
  /// Sends a code for [login], an email address or a phone number in
  /// international form, such as +9779841234567. Starting again sends a
  /// new code and stops the earlier one.
  Future<ResetCodeSent> start(String login);

  /// Checks the six-digit [code] of the reset [resetId] and keeps the
  /// reset token it earns.
  Future<void> verifyCode({required String resetId, required String code});

  /// Sets [password] with the kept reset token. A refused password keeps
  /// the token, so another can be tried; success spends it.
  Future<void> setPassword(String password);

  /// Drops the reset token, when the person leaves the reset.
  void forget();
}
