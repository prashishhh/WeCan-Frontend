import 'package:we_can/features/registration/domain/code_delivery.dart';

/// What the Verify code screen needs from Get started.
final class VerifyCodeArgs {
  const VerifyCodeArgs({required this.delivery, required this.destination});

  /// Where the first code went.
  final CodeDelivery delivery;

  /// The number (E.164) or email as entered. Kept only in memory, to offer
  /// it to the sign-in page when an account already exists.
  final String destination;
}
