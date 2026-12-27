import 'package:we_can/features/registration/domain/identity_provider.dart';

/// What the sign-in route needs, passed in memory only.
final class SignInArgs {
  const SignInArgs({this.loginHint, this.provider, this.firstTime = false});

  /// Prefills the sign-in page, such as the address just registered.
  final String? loginHint;

  /// The Apple or Google button that opened sign-in, if any.
  final IdentityProvider? provider;

  /// True straight after creating the account, which shows
  /// "Welcome to WeCan" instead of "Welcome back".
  final bool firstTime;
}
