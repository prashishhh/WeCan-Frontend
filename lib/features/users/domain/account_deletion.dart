/// An account that waits for its deletion.
final class AccountDeletion {
  const AccountDeletion({required this.deletesAt, this.needsAppleStep = false});

  /// Everything is gone for good after this. Until then signing in can keep
  /// the account.
  final DateTime deletesAt;

  /// Whether the person has to end "Sign in with Apple" for WeCan
  /// themselves, because the backend could not.
  final bool needsAppleStep;

  /// How long an account waits.
  static const wait = Duration(days: 30);
}
