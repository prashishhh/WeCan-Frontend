import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';

/// Calls `/api/v1/password-reset`: start, verify-otp and complete. The
/// routes are anonymous, so no access token is sent, and every body is
/// JSON.
///
/// Failures arrive as [AppException] from [ApiClient]; an answer that does
/// not match the contract is reported as [AppFailure.unexpected] without
/// echoing what was received.
final class PasswordResetApi {
  const PasswordResetApi(this._client);

  final ApiClient _client;

  static const _base = 'api/v1/password-reset';

  static const _malformed = AppException(AppFailure.unexpected);

  /// `POST /start`. Answers 202 with where the code went.
  Future<ResetCodeSent> start(String login) async {
    final data = await _client.request<Object?>(
      '$_base/start',
      method: 'POST',
      data: {'login': login},
    );
    if (data is! Map) throw _malformed;
    final resetId = data['resetId'];
    final masked = data['maskedDestination'];
    final channel = switch (data['deliveryChannel']) {
      'email' => ResetChannel.email,
      'whatsapp' => ResetChannel.whatsApp,
      _ => null,
    };
    final lifetime = data['otpExpiresInSeconds'];
    final resend = data['resendAvailableInSeconds'];
    if (resetId is! String ||
        resetId.isEmpty ||
        masked is! String ||
        channel == null ||
        lifetime is! int ||
        resend is! int) {
      throw _malformed;
    }
    return ResetCodeSent(
      resetId: resetId,
      maskedDestination: masked,
      channel: channel,
      codeLifetime: Duration(seconds: lifetime),
      resendAfter: Duration(seconds: resend),
    );
  }

  /// `POST /verify-otp`. Answers 200 with the one-use reset token.
  Future<String> verifyOtp({
    required String resetId,
    required String otp,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/verify-otp',
      method: 'POST',
      data: {'resetId': resetId, 'otp': otp},
    );
    final token = data is Map ? data['resetToken'] : null;
    if (token is! String || token.isEmpty) throw _malformed;
    return token;
  }

  /// `POST /complete`. Answers 200 once the password has changed.
  Future<void> complete({
    required String resetToken,
    required String password,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/complete',
      method: 'POST',
      data: {'resetToken': resetToken, 'password': password},
    );
    if (data is! Map || data['status'] != 'passwordChanged') throw _malformed;
  }
}
