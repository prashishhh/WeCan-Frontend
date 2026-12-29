import 'package:we_can/features/registration/domain/identity_provider.dart';

/// The ways into the account.
final class SignInMethods {
  const SignInMethods({required this.hasPassword, required this.providers});

  final bool hasPassword;
  final List<IdentityProvider> providers;

  /// Whether [provider] can go without locking the person out.
  bool canRemove(IdentityProvider provider) =>
      hasPassword || providers.any((other) => other != provider);
}
