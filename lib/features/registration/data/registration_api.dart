import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';

/// Calls `/api/v1/registration`: start, verify-otp and resend-otp.
///
/// Every body is JSON. Failures arrive as [AppException] from
/// [ApiClient]; an answer that does not match the contract is reported as
/// [AppFailure.unexpected] without echoing what was received.
final class RegistrationApi {
  const RegistrationApi(this._client);

  final ApiClient _client;

  static const _base = 'api/v1/registration';
  static const _idempotencyHeader = 'Idempotency-Key';

  /// `POST /start`. Answers 202 with the code's delivery details.
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    final body = switch (channel) {
      RegistrationChannel.whatsApp => {
        'method': 'phone',
        'phoneNumber': destination,
      },
      RegistrationChannel.email => {'method': 'email', 'email': destination},
    };
    final data = await _client.request<Object?>(
      '$_base/start',
      method: 'POST',
      data: body,
      headers: {_idempotencyHeader: idempotencyKey},
    );
    return _codeDelivery(data);
  }

  /// `POST /verify-otp`. Answers 200 with the outcome and, for a new or
  /// resumed sign-up, the registration token.
  Future<VerifyOtpResponse> verifyOtp({
    required String registrationId,
    required String otp,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/verify-otp',
      method: 'POST',
      data: {'registrationId': registrationId, 'otp': otp},
    );
    if (data is! Map) throw _malformed;
    final status = data['status'];
    final nextStep = data['nextStep'];
    if (status is! String || nextStep is! String) throw _malformed;
    final token = data['registrationToken'];
    final expires = data['tokenExpiresAt'];
    return VerifyOtpResponse(
      status: status,
      nextStep: nextStep,
      registrationToken: token is String && token.isNotEmpty ? token : null,
      tokenExpiresAt: expires is String ? DateTime.tryParse(expires) : null,
    );
  }

  /// `POST /resend-otp`. Answers 202 in the same shape as [start].
  Future<CodeDelivery> resendOtp({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/resend-otp',
      method: 'POST',
      data: {'registrationId': registrationId},
      headers: {_idempotencyHeader: idempotencyKey},
    );
    return _codeDelivery(data);
  }

  static CodeDelivery _codeDelivery(Object? data) {
    if (data is! Map) throw _malformed;
    final id = data['registrationId'];
    final masked = data['maskedDestination'];
    final channel = switch (data['deliveryChannel']) {
      'whatsapp' => RegistrationChannel.whatsApp,
      'email' => RegistrationChannel.email,
      _ => null,
    };
    final expires = data['otpExpiresInSeconds'];
    final resend = data['resendAvailableInSeconds'];
    if (id is! String ||
        id.isEmpty ||
        masked is! String ||
        channel == null ||
        expires is! int ||
        resend is! int ||
        expires < 0 ||
        resend < 0) {
      throw _malformed;
    }
    return CodeDelivery(
      registrationId: id,
      maskedDestination: masked,
      channel: channel,
      codeLifetime: Duration(seconds: expires),
      resendAfter: Duration(seconds: resend),
    );
  }

  static const _malformed = AppException(AppFailure.unexpected);
}

/// The body of a successful `verify-otp` answer.
final class VerifyOtpResponse {
  const VerifyOtpResponse({
    required this.status,
    required this.nextStep,
    this.registrationToken,
    this.tokenExpiresAt,
  });

  /// `verified`, `registrationPending` (resumed) or `accountExists`.
  final String status;
  final String nextStep;

  /// Bearer credential for the next sign-up steps, valid about 30 minutes.
  /// Never logged or shown.
  final String? registrationToken;
  final DateTime? tokenExpiresAt;

  /// Hides the token if this object is ever printed.
  @override
  String toString() => 'VerifyOtpResponse($status, $nextStep)';
}
