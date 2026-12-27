import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/login_repository.dart';
import 'package:we_can/features/login/domain/sign_up_needed.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';

/// An offline stand-in for [LoginRepository], so the flow can be tried on
/// a phone or in a browser without a running server.
///
/// Signing in skips the browser page and succeeds after a short pause. The
/// first tap on Apple or Google acts as for a new person and leads to
/// sign-up; after that, or once anyone has signed in, they sign in too. The session lives in memory only, so it ends when the app is closed.
final class DemoLoginRepository implements LoginRepository {
  DemoLoginRepository({this.displayName = 'Alex'});

  final String displayName;
  bool _signedIn = false;
  bool _hasAccount = false;

  static const _delay = Duration(milliseconds: 700);

  @override
  Future<void> signIn({String? loginHint, IdentityProvider? provider}) async {
    await Future<void>.delayed(_delay);
    if (provider != null && !_hasAccount) {
      _hasAccount = true;
      throw SignUpNeeded(
        ProviderHandoff(code: 'demo', verifier: 'demo', provider: provider),
      );
    }
    _hasAccount = true;
    _signedIn = true;
  }

  @override
  Future<bool> hasSession() async => _signedIn;

  @override
  Future<Account> currentAccount() async =>
      Account(id: 'demo', displayName: displayName);

  @override
  Future<void> signOut() async => _signedIn = false;
}
