/// What the sign-in route needs, passed in memory only.
final class SignInArgs {
  const SignInArgs({this.loginHint, this.firstTime = false});

  /// Prefills the sign-in page, such as the address just registered.
  final String? loginHint;

  /// True straight after creating the account, which shows
  /// "Welcome to WeCan" instead of "Welcome back".
  final bool firstTime;
}
