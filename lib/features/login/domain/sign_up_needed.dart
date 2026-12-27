import 'package:we_can/features/registration/domain/provider_handoff.dart';

/// Thrown by `LoginRepository.signIn` when the person used Apple or Google
/// on the sign-in page but has no account yet.
///
/// Sign-up continues with [handoff]. Nothing was signed in.
final class SignUpNeeded implements Exception {
  const SignUpNeeded(this.handoff);

  final ProviderHandoff handoff;

  @override
  String toString() => 'SignUpNeeded';
}
