import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';

/// Stands in for the backend in debug builds started with
/// `--dart-define=DEMO_REGISTRATION=true`, so the sign-up screens can be
/// tried on a phone or in a browser without a running server.
///
/// Nothing leaves the device and nothing is stored. Codes:
/// `123456` verifies, `000000` answers "account exists", and any other
/// code is wrong. A new code can be requested after 30 seconds.
///
/// A verified demo sign-up skips personal details, which are not built
/// yet, and goes on to the username. The usernames in [takenUsernames] are
/// taken; every other valid name is free. Suggestions come from
/// [displayName].
final class DemoRegistrationRepository implements RegistrationRepository {
  static const _delay = Duration(milliseconds: 600);

  /// The display name the demo pretends was saved in personal details.
  static const displayName = 'Alex Morgan';

  /// Usernames the demo reports as taken.
  static const takenUsernames = {'taken', 'admin', 'wecan'};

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
      '123456' => const CodeVerified(nextStep: 'username', resumed: false),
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

  @override
  Future<List<String>> suggestUsernames() async {
    await Future<void>.delayed(_delay);
    final parts = displayName.toLowerCase().split(' ');
    return [
      parts.join(),
      parts.join('.'),
      '${parts.join('_')}7',
      '${parts.first}.${parts.last[0]}',
    ];
  }

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (UsernameRules.check(username) != null) {
      return UsernameAvailability.notAllowed;
    }
    return takenUsernames.contains(username)
        ? UsernameAvailability.taken
        : UsernameAvailability.available;
  }

  @override
  Future<String> saveUsername(String username) async {
    await Future<void>.delayed(_delay);
    if (takenUsernames.contains(username)) {
      throw const AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'username_unavailable',
      );
    }
    return 'consents';
  }
}
