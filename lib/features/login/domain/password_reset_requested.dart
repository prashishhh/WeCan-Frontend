/// Thrown by `LoginRepository.signIn` when the person tapped "Forgot
/// password?" on the sign-in page instead of signing in.
///
/// [loginHint] is the email address or phone number they had typed there,
/// if any, to prefill Reset your password. Nothing was signed in.
final class PasswordResetRequested implements Exception {
  const PasswordResetRequested({this.loginHint});

  final String? loginHint;

  @override
  String toString() => 'PasswordResetRequested';
}
