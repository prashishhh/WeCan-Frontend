/// Where a password reset code was sent.
enum ResetChannel { email, whatsApp }

/// The answer to starting a password reset.
///
/// The server gives the same answer whether or not an account has the
/// email address or number, so the app never learns or shows that.
final class ResetCodeSent {
  const ResetCodeSent({
    required this.resetId,
    required this.maskedDestination,
    required this.channel,
    required this.codeLifetime,
    required this.resendAfter,
  });

  /// The reset the code belongs to. Kept out of logs because it links
  /// requests to one person.
  final String resetId;

  /// The email address or number with most characters hidden by the
  /// server, ready to show as it is.
  final String maskedDestination;

  final ResetChannel channel;

  /// How long the code works after it was sent.
  final Duration codeLifetime;

  /// How long to wait before another code may be requested.
  final Duration resendAfter;

  @override
  String toString() => 'ResetCodeSent(${channel.name})';
}
