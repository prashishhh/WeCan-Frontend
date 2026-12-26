/// Thrown when the person closes the sign-in page or chooses not to sign
/// in, for example at the five-device limit. Nothing changed.
final class SignInCancelled implements Exception {
  const SignInCancelled();

  @override
  String toString() => 'SignInCancelled';
}
