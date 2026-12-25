import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

/// Stands in for the backend in debug builds started with
/// `--dart-define=DEMO_REGISTRATION=true`, so the sign-up screens can be
/// tried on a phone or in a browser without a running server.
///
/// Nothing leaves the device and nothing is stored. Codes:
/// `123456` verifies, `000000` answers "account exists", and any other
/// code is wrong. A new code can be requested after 30 seconds.
final class DemoRegistrationRepository implements RegistrationRepository {
  static const _delay = Duration(milliseconds: 600);

  @override
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(_delay);
    return _delivery(destination, channel);
  }

  @override
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  }) async {
    await Future<void>.delayed(_delay);
    return switch (code) {
      '123456' => const CodeVerified(
        nextStep: 'personalDetails',
        resumed: false,
      ),
      '000000' => const AccountAlreadyExists(),
      _ => throw const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_or_expired_code',
      ),
    };
  }

  @override
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(_delay);
    final channel = registrationId.startsWith('demo-email')
        ? RegistrationChannel.email
        : RegistrationChannel.whatsApp;
    return CodeDelivery(
      registrationId: registrationId,
      maskedDestination: registrationId.substring(
        registrationId.indexOf(':') + 1,
      ),
      channel: channel,
      codeLifetime: const Duration(minutes: 5),
      resendAfter: const Duration(seconds: 30),
    );
  }

  static CodeDelivery _delivery(
    String destination,
    RegistrationChannel channel,
  ) {
    final masked = _mask(destination, channel);
    return CodeDelivery(
      registrationId:
          '${channel == RegistrationChannel.email ? 'demo-email' : 'demo-phone'}:$masked',
      maskedDestination: masked,
      channel: channel,
      codeLifetime: const Duration(minutes: 5),
      resendAfter: const Duration(seconds: 30),
    );
  }

  /// Hides most characters, roughly as the backend does.
  static String _mask(String destination, RegistrationChannel channel) {
    if (channel == RegistrationChannel.email) {
      final at = destination.indexOf('@');
      if (at < 1) return destination;
      return '${destination[0]}•••${destination.substring(at)}';
    }
    if (destination.length < 7) return destination;
    final end = destination.substring(destination.length - 3);
    return '${destination.substring(0, 4)}•••••$end';
  }
}
