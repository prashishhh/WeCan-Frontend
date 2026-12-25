/// What the server said about a username.
enum UsernameAvailability {
  /// Free to take.
  available,

  /// Someone already has it.
  taken,

  /// Reserved, or refused by the server's own rules.
  notAllowed,
}
