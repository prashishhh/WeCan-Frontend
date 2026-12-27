/// Where a sign-up step sends the person when it cannot simply continue.
enum RegistrationDetour {
  /// The registration token expired; verify again from Get started.
  sessionExpired,

  /// Personal details are missing on the server.
  personalDetails,

  /// The username was taken after it was saved.
  username,

  /// The number or email already has an account; sign in instead.
  accountExists,

  /// The team has to look at this sign-up first, and nobody has asked yet.
  reviewRequired,

  /// The team was asked and has not answered.
  reviewWaiting,

  /// The team said no.
  reviewRefused,
}
