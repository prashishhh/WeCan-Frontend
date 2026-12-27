import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/domain/password_reset_repository.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';

/// An offline stand-in for [PasswordResetRepository], for demo mode.
///
/// Nothing leaves the device. The code `123456` works and any other code
/// is wrong; `password123456789` is refused as too common. A new code can
/// be requested after 30 seconds.
final class DemoPasswordResetRepository implements PasswordResetRepository {
  static const _delay = Duration(milliseconds: 600);

  bool _verified = false;

  @override
  Future<ResetCodeSent> start(String login) async {
    await Future<void>.delayed(_delay);
    _verified = false;
    final email = login.contains('@');
    return ResetCodeSent(
      resetId: 'demo-reset',
      maskedDestination: email ? _maskEmail(login) : _maskPhone(login),
      channel: email ? ResetChannel.email : ResetChannel.whatsApp,
      codeLifetime: const Duration(minutes: 10),
      resendAfter: const Duration(seconds: 30),
    );
  }

  @override
  Future<void> verifyCode({
    required String resetId,
    required String code,
  }) async {
    await Future<void>.delayed(_delay);
    if (code != '123456') {
      throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_or_expired_code',
      );
    }
    _verified = true;
  }

  @override
  Future<void> setPassword(String password) async {
    await Future<void>.delayed(_delay);
    final code = !_verified
        ? 'invalid_or_expired_reset_token'
        : password.length < PasswordRules.minLength
        ? 'password_too_short'
        : password.length > PasswordRules.maxLength
        ? 'password_too_long'
        : password == 'password123456789'
        ? 'password_blocked'
        : null;
    if (code != null) {
      throw AppException(AppFailure.validation, statusCode: 400, code: code);
    }
    _verified = false;
  }

  @override
  void forget() => _verified = false;

  static String _maskEmail(String email) {
    final at = email.indexOf('@');
    return '${email[0]}•••${email.substring(at)}';
  }

  static String _maskPhone(String phone) =>
      '${phone.substring(0, 4)} ••••••${phone.substring(phone.length - 2)}';
}
