/// What checking a correct code led to.
sealed class CodeVerification {
  const CodeVerification();
}

/// The code was right and sign-up continues. The registration token was
/// already kept in secure storage by the repository; it never reaches the
/// screens.
final class CodeVerified extends CodeVerification {
  const CodeVerified({required this.nextStep, required this.resumed});

  /// The step the server chose, such as `personalDetails`, or
  /// `resumeRegistration` for a sign-up started earlier.
  final String nextStep;

  /// Whether an earlier, unfinished sign-up for the same number or email
  /// continues instead of a new one.
  final bool resumed;
}

/// The number or email already belongs to an account, so the person signs
/// in instead.
final class AccountAlreadyExists extends CodeVerification {
  const AccountAlreadyExists();
}
