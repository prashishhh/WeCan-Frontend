import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/data/login_api.dart';
import 'package:we_can/features/login/data/login_client.dart';
import 'package:we_can/features/login/data/pkce.dart';
import 'package:we_can/features/login/data/session_vault.dart';
import 'package:we_can/features/login/data/token_set.dart';
import 'package:we_can/features/login/data/web_authenticator.dart';
import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
import 'package:we_can/features/login/domain/login_repository.dart';
import 'package:we_can/features/login/domain/password_reset_requested.dart';
import 'package:we_can/features/login/domain/sign_in_cancelled.dart';
import 'package:we_can/features/login/domain/sign_up_needed.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';

/// Signs in with the authorization code flow and PKCE (RFC 8252), keeping
/// the refresh token in [SessionVault] and the access token in memory.
final class RemoteLoginRepository implements LoginRepository {
  RemoteLoginRepository({
    required this._api,
    required this._vault,
    required this._browser,
    required this._issuer,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final LoginApi _api;
  final SessionVault _vault;
  final WebAuthenticator _browser;
  final Uri _issuer;
  final DateTime Function() _now;

  TokenSet? _tokens;

  /// A refresh in flight, shared so two callers never spend the same
  /// rotating refresh token.
  Future<String>? _refreshing;

  @override
  Future<void> signIn({String? loginHint, IdentityProvider? provider}) async =>
      _keep(await _authorize(loginHint: loginHint, provider: provider));

  @override
  Future<IdentityCheck> confirmIdentity() async {
    final owner = await currentAccount();
    final TokenSet fresh;
    try {
      fresh = await _authorize();
    } on SignInCancelled {
      return IdentityCheck.cancelled;
    } on PasswordResetRequested {
      return IdentityCheck.cancelled;
    } on SignUpNeeded {
      return IdentityCheck.otherAccount;
    }
    final Account who;
    try {
      who = await _api.me(fresh.accessToken);
    } on AppException {
      await _end(fresh.accessToken);
      rethrow;
    }
    if (who.id != owner.id) {
      await _end(fresh.accessToken);
      return IdentityCheck.otherAccount;
    }
    String? before;
    try {
      before = await _accessToken();
    } on AppException {
      // The old session is gone already.
    }
    await _keep(fresh);
    if (before != null) await _end(before);
    return IdentityCheck.confirmed;
  }

  /// Ends a session this phone no longer uses. Nothing depends on it: the
  /// server ends an unused one by itself.
  Future<void> _end(String accessToken) async {
    try {
      await _api.signOutCurrent(accessToken);
    } on AppException {
      // Offline or already ended.
    }
  }

  /// Opens the sign-in page and redeems the code it returns.
  Future<TokenSet> _authorize({
    String? loginHint,
    IdentityProvider? provider,
  }) async {
    final pkce = Pkce.generate();
    final state = Pkce.randomToken();
    final hint = loginHint?.trim();
    final url = _issuer
        .resolve('connect/authorize')
        .replace(
          queryParameters: {
            'client_id': LoginClient.id,
            'redirect_uri': LoginClient.redirectUri,
            'response_type': 'code',
            'scope': LoginClient.scope,
            'state': state,
            'code_challenge': pkce.challenge,
            'code_challenge_method': Pkce.method,
            if (hint != null && hint.isNotEmpty) 'login_hint': hint,
            // Skips the page. A backend that does not know it shows the page.
            'provider': ?provider?.name,
          },
        );
    final result = await _browser.authenticate(
      url,
      callbackScheme: LoginClient.callbackScheme,
    );

    final query = result.queryParameters;
    // A reply to some other request, or a forged one, is never redeemed.
    if (query['state'] != state) {
      throw const AppException(AppFailure.unexpected);
    }
    switch (query['error']) {
      case null:
        break;
      case 'access_denied':
        throw const SignInCancelled();
      case 'temporarily_unavailable':
        throw const AppException(AppFailure.server);
      default:
        throw const AppException(AppFailure.unexpected);
    }
    // "Forgot password?" on the page returns here instead of a code.
    if (query['password_reset'] == 'requested') {
      // The hint arrives in a URL anyone could craft: it only prefills a
      // field, and anything long or with control characters is dropped.
      final typed = query['login_hint']?.trim() ?? '';
      final usable =
          typed.isNotEmpty &&
          typed.length <= LoginClient.maxLoginHintLength &&
          !typed.contains(RegExp(r'[\x00-\x1F\x7F]'));
      throw PasswordResetRequested(loginHint: usable ? typed : hint);
    }
    // A new person used Apple or Google: there is no account to sign in to
    // yet, and this code starts one.
    final registrationCode = query['registration_code'];
    if (registrationCode != null && registrationCode.isNotEmpty) {
      throw SignUpNeeded(
        ProviderHandoff(
          code: registrationCode,
          verifier: pkce.verifier,
          // Not what the app asked for: the person may have changed their
          // mind on the page.
          provider: IdentityProvider.tryParse(query['provider']),
        ),
      );
    }
    final code = query['code'];
    if (code == null || code.isEmpty) {
      throw const AppException(AppFailure.unexpected);
    }
    return _api.exchangeCode(code: code, verifier: pkce.verifier, now: _now());
  }

  @override
  Future<bool> hasSession() async =>
      _tokens != null || await _vault.readRefreshToken() != null;

  @override
  Future<Account> currentAccount() async {
    try {
      return await _api.me(await _accessToken());
    } on AppException catch (error) {
      if (error.failure != AppFailure.unauthorized) rethrow;
      // The token may have been refused just as it expired: renew once.
      _tokens = null;
      return _api.me(await _accessToken());
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (await hasSession()) {
        await _api.signOutCurrent(await _accessToken());
      }
    } on AppException {
      // Offline or already ended: the device forgets the session anyway,
      // and the server ends it after 30 days unused.
    } finally {
      await _forget();
    }
  }

  /// A current access token, renewed with the refresh token when stale.
  Future<String> _accessToken() async {
    final tokens = _tokens;
    if (tokens != null && !tokens.isStale(_now())) return tokens.accessToken;
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh() async {
    final refreshToken =
        _tokens?.refreshToken ?? await _vault.readRefreshToken();
    if (refreshToken == null) {
      throw const AppException(AppFailure.unauthorized);
    }
    try {
      final tokens = await _api.refresh(
        refreshToken: refreshToken,
        now: _now(),
      );
      await _keep(tokens);
      return tokens.accessToken;
    } on AppException catch (error) {
      // invalid_grant: the session was signed out, replaced or expired.
      if (error.failure == AppFailure.validation ||
          error.failure == AppFailure.unauthorized) {
        await _forget();
        throw const AppException(AppFailure.unauthorized);
      }
      rethrow;
    }
  }

  Future<void> _keep(TokenSet tokens) async {
    _tokens = tokens;
    await _vault.saveRefreshToken(tokens.refreshToken);
  }

  Future<void> _forget() async {
    _tokens = null;
    await _vault.clear();
  }
}
