import 'package:we_can/features/registration/domain/registration_channel.dart';

/// A verification code the server has sent for a sign-up, as returned by
/// starting registration or asking for a new code.
final class CodeDelivery {
  const CodeDelivery({
    required this.registrationId,
    required this.maskedDestination,
    required this.channel,
    required this.codeLifetime,
    required this.resendAfter,
  });

  /// The sign-up the code belongs to. Not secret on its own, but kept out
  /// of logs because it links requests to one person.
  final String registrationId;

  /// The number or address with most characters hidden by the server,
  /// ready to show as it is.
  final String maskedDestination;

  /// Where the code went: WhatsApp for a phone number, or email.
  final RegistrationChannel channel;

  /// How long the code works after it was sent.
  final Duration codeLifetime;

  /// How long to wait before another code may be requested.
  final Duration resendAfter;
}
