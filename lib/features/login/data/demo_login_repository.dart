import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/login_repository.dart';

/// An offline stand-in for [LoginRepository], so the flow can be tried on
/// a phone or in a browser without a running server.
///
/// Signing in skips the browser page and succeeds after a short pause. The
/// session lives in memory only, so it ends when the app is closed.
final class DemoLoginRepository implements LoginRepository {
  DemoLoginRepository({this.displayName = 'Alex'});

  final String displayName;
  bool _signedIn = false;

  static const _delay = Duration(milliseconds: 700);

  @override
  Future<void> signIn({String? loginHint}) async {
    await Future<void>.delayed(_delay);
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
