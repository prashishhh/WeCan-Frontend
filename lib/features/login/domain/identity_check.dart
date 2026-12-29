/// How it ended when somebody was asked to sign in once more, before a step
/// that only the owner of the account may take.
enum IdentityCheck {
  confirmed,

  /// The sign-in page was closed.
  cancelled,

  /// Somebody signed in to another account. Nothing changed on this phone.
  otherAccount,
}
