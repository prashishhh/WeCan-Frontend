import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';

/// Starts a sign-up and checks its verification code.
///
/// Failures are thrown as `AppException`, whose `code` carries the
/// backend's stable error code, such as `invalid_or_expired_code`.
abstract interface class RegistrationRepository {
  /// Sends a code to [destination]: an E.164 mobile number for
  /// [RegistrationChannel.whatsApp], or an email address.
  ///
  /// [idempotencyKey] is new for each tap and reused only to retry it.
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  });

  /// Checks a six-digit [code]. On success the registration token for the
  /// next steps is stored securely before this returns.
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  });

  /// Sends a fresh code to the same number or email; earlier codes stop
  /// working.
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  });
}
