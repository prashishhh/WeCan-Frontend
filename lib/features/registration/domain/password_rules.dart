/// The backend's password length rule. The server also refuses common
/// passwords from its blocklist, which the app cannot check.
abstract final class PasswordRules {
  static const minLength = 15;
  static const maxLength = 128;

  /// Whether [password] has an allowed length. Counts UTF-16 code units,
  /// as the server's .NET check does.
  static bool hasValidLength(String password) =>
      password.length >= minLength && password.length <= maxLength;
}
