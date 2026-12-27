import 'package:we_can/features/registration/domain/identity_provider.dart';

/// Proof that a new person signed in with Apple or Google on the sign-in
/// page, exchanged once for a registration token.
///
/// The [code] works once, for two minutes, and only together with the
/// [verifier] of the request that produced it, so a code intercepted on
/// its way to the app is useless.
final class ProviderHandoff {
  const ProviderHandoff({
    required this.code,
    required this.verifier,
    this.provider,
  });

  final String code;

  /// The PKCE verifier of the same authorization request.
  final String verifier;

  /// The provider the person used, when the page said so. Signing in after
  /// sign-up goes straight back to it.
  final IdentityProvider? provider;

  /// Hides both values if this object is ever printed.
  @override
  String toString() => 'ProviderHandoff';
}
