import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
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
  DemoLoginRepository({this.displayName = 'Alex', this._clock = DateTime.now});

  final String displayName;
  final DateTime Function() _clock;
  DateTime? _signedInAt;
  bool _signedIn = false;
  bool _hasAccount = false;

  static const _delay = Duration(milliseconds: 700);

  /// How long the backend trusts a sign-in for the most careful steps.
  static const _recent = Duration(minutes: 10);

  /// Whether the last sign-in was in the last ten minutes.
  bool get isRecentlySignedIn {
    final signedInAt = _signedInAt;
    return signedInAt != null && _clock().difference(signedInAt) <= _recent;
  }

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
    _signedInAt = _clock();
  }

  @override
  Future<IdentityCheck> confirmIdentity() async {
    await Future<void>.delayed(_delay);
    _signedInAt = _clock();
    return IdentityCheck.confirmed;
  }

  @override
  Future<bool> hasSession() async => _signedIn;

  @override
  Future<Account> currentAccount() async =>
      Account(id: 'demo', displayName: displayName);

  @override
  Future<void> signOut() async => _signedIn = false;
}
