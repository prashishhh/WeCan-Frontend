import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/data/password_reset_api.dart';
import 'package:we_can/features/login/domain/password_reset_repository.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';

/// Resets a password through [PasswordResetApi], keeping the reset token
/// in memory only.
final class RemotePasswordResetRepository implements PasswordResetRepository {
  RemotePasswordResetRepository({required this._api});

  final PasswordResetApi _api;

  String? _resetToken;

  @override
  Future<ResetCodeSent> start(String login) {
    _resetToken = null;
    return _api.start(login);
  }

  @override
  Future<void> verifyCode({
    required String resetId,
    required String code,
  }) async {
    _resetToken = await _api.verifyOtp(resetId: resetId, otp: code);
  }

  @override
  Future<void> setPassword(String password) async {
    final token = _resetToken;
    if (token == null) {
      throw const AppException(
        AppFailure.validation,
        code: 'invalid_or_expired_reset_token',
      );
    }
    try {
      await _api.complete(resetToken: token, password: password);
    } on AppException catch (error) {
      // A refused password keeps the token; anything else may have used it.
      if (!error.code.isPasswordRule) _resetToken = null;
      rethrow;
    }
    _resetToken = null;
  }

  @override
  void forget() => _resetToken = null;
}

extension on String? {
  bool get isPasswordRule => switch (this) {
    'password_too_short' || 'password_too_long' || 'password_blocked' => true,
    _ => false,
  };
}
