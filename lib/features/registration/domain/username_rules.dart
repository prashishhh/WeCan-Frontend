/// A username rule that the typed name breaks.
enum UsernameRule {
  /// Fewer than [UsernameRules.minLength] characters.
  tooShort,

  /// More than [UsernameRules.maxLength] characters.
  tooLong,

  /// A character other than a–z, 0–9, underscore or period.
  invalidCharacter,

  /// A period as the first or last character.
  periodAtEdge,

  /// Two periods next to each other.
  consecutivePeriods,
}

/// The backend's username rules, checked on the device first so people get
/// an answer before any request. The server checks again and also refuses
/// reserved names.
abstract final class UsernameRules {
  static const minLength = 3;
  static const maxLength = 30;

  static final _allowed = RegExp(r'^[a-z0-9_.]*$');

  /// Returns the first rule [username] breaks, or null when it may be
  /// checked with the server.
  static UsernameRule? check(String username) {
    if (!_allowed.hasMatch(username)) return UsernameRule.invalidCharacter;
    if (username.length < minLength) return UsernameRule.tooShort;
    if (username.length > maxLength) return UsernameRule.tooLong;
    if (username.startsWith('.') || username.endsWith('.')) {
      return UsernameRule.periodAtEdge;
    }
    if (username.contains('..')) return UsernameRule.consecutivePeriods;
    return null;
  }
}
