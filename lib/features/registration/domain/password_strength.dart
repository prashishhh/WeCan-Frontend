import 'package:we_can/features/registration/domain/password_rules.dart';

/// A rough hint of how hard a new password is to guess, shown under the
/// field. Length matters most, so a few words together score well.
enum PasswordStrength {
  /// Shorter than the server allows.
  tooShort,

  /// Long enough.
  good,

  /// Long, or several words.
  strong;

  /// The hint for [password]. The server still refuses common passwords,
  /// which the app cannot check.
  static PasswordStrength of(String password) {
    if (!PasswordRules.hasValidLength(password)) return tooShort;
    final words = password.trim().split(RegExp(r'\s+')).length;
    return password.length >= 20 || words >= 3 ? strong : good;
  }
}
