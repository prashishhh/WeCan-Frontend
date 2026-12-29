import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/login/data/login_api.dart';
import 'package:we_can/features/login/data/pkce.dart';
import 'package:we_can/features/login/data/remote_login_repository.dart';
import 'package:we_can/features/login/data/session_vault.dart';
import 'package:we_can/features/login/data/web_authenticator.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
import 'package:we_can/features/login/domain/password_reset_requested.dart';
import 'package:we_can/features/login/domain/sign_in_cancelled.dart';
import 'package:we_can/features/login/domain/sign_up_needed.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// Answers queued responses in order and records each request.
final class _Backend implements HttpClientAdapter {
  final answers = <(int, Object)>[];
  final requests = <RequestOptions>[];
  final bodies = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<Object?>? cancelFuture,
  ) async {
    requests.add(options);
    bodies.add(
      requestStream == null
          ? ''
          : utf8.decode(await requestStream.expand((c) => c).toList()),
    );
    final (status, body) = answers.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Plays the sign-in page: records the URL and redirects back.
final class _Browser implements WebAuthenticator {
  Uri? opened;

  /// Builds the redirect from the request, such as echoing its state.
  Uri Function(Uri request)? reply;

  @override
  Future<Uri> authenticate(Uri url, {required String callbackScheme}) async {
    opened = url;
    expect(callbackScheme, 'com.wecan.app');
    final answer = reply;
    if (answer == null) throw const SignInCancelled();
    return answer(url);
  }
}

Uri _code(Uri request) => Uri.parse(
  'com.wecan.app:/oauth/callback?code=c1'
  '&state=${request.queryParameters['state']}',
);

const _tokens = {
  'access_token': 'access-1',
  'refresh_token': 'refresh-1',
  'expires_in': 900,
  'token_type': 'Bearer',
};

void main() {
  late _Backend backend;
  late _Browser browser;
  late DateTime now;

  RemoteLoginRepository repository() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:5080/',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = backend;
    return RemoteLoginRepository(
      api: LoginApi(ApiClient(dio)),
      vault: SessionVault(),
      browser: browser,
      issuer: Uri.parse('http://127.0.0.1:5080/'),
      clock: () => now,
    );
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    backend = _Backend();
    browser = _Browser();
    now = DateTime.utc(2027);
  });

  test('PKCE matches the RFC 7636 example', () {
    expect(Pkce.randomToken(), hasLength(43));
    const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    expect(challenge, 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
  });

  test('signs in with PKCE and keeps only the refresh token', () async {
    browser.reply = _code;
    backend.answers.add((200, _tokens));
    final login = repository();
    await login.signIn(loginHint: 'alex@example.com');

    final query = browser.opened!.queryParameters;
    expect(browser.opened!.path, '/connect/authorize');
    expect(query['client_id'], 'wecan-app');
    expect(query['redirect_uri'], 'com.wecan.app:/oauth/callback');
    expect(query['response_type'], 'code');
    expect(query['scope'], 'profile:read sessions:manage offline_access');
    expect(query['code_challenge_method'], 'S256');
    expect(query['login_hint'], 'alex@example.com');
    expect(query['state'], hasLength(43));
    expect(query, isNot(contains('provider')));

    final form = Uri.splitQueryString(backend.bodies.single);
    expect(backend.requests.single.path, 'connect/token');
    expect(form['grant_type'], 'authorization_code');
    expect(form['code'], 'c1');
    expect(form['client_id'], 'wecan-app');
    // The verifier sent is the one behind the challenge.
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(form['code_verifier']!)).bytes)
        .replaceAll('=', '');
    expect(challenge, query['code_challenge']);

    expect(await SessionVault().readRefreshToken(), 'refresh-1');
    expect(await login.hasSession(), isTrue);
  });

  test('a reply with another state is never redeemed', () async {
    browser.reply = (_) =>
        Uri.parse('com.wecan.app:/oauth/callback?code=c1&state=forged');
    await expectLater(repository().signIn(), throwsA(isA<AppException>()));
    expect(backend.requests, isEmpty);
    expect(await SessionVault().readRefreshToken(), isNull);
  });

  test('closing the page or declining is a cancel', () async {
    await expectLater(repository().signIn(), throwsA(isA<SignInCancelled>()));
    browser.reply = (request) => Uri.parse(
      'com.wecan.app:/oauth/callback?error=access_denied'
      '&state=${request.queryParameters['state']}',
    );
    await expectLater(repository().signIn(), throwsA(isA<SignInCancelled>()));
  });

  test(
    'a stale access token is renewed and the new refresh token kept',
    () async {
      browser.reply = _code;
      backend.answers.addAll([
        (200, _tokens),
        (
          200,
          {
            ..._tokens,
            'access_token': 'access-2',
            'refresh_token': 'refresh-2',
          },
        ),
        (200, {'id': 'u1', 'displayName': 'Alex'}),
      ]);
      final login = repository();
      await login.signIn();
      now = now.add(const Duration(minutes: 15));

      final account = await login.currentAccount();
      expect(account.displayName, 'Alex');
      expect(Uri.splitQueryString(backend.bodies[1]), {
        'grant_type': 'refresh_token',
        'refresh_token': 'refresh-1',
        'client_id': 'wecan-app',
      });
      expect(backend.requests[2].headers['Authorization'], 'Bearer access-2');
      expect(await SessionVault().readRefreshToken(), 'refresh-2');
      expect(account.toString(), isNot(contains('Alex')));
    },
  );

  test('a session ended on the server is forgotten', () async {
    FlutterSecureStorage.setMockInitialValues({
      SessionVault.refreshTokenKey: 'refresh-old',
    });
    backend.answers.add((400, {'error': 'invalid_grant'}));
    final login = repository();
    await expectLater(
      login.currentAccount(),
      throwsA(
        isA<AppException>().having(
          (e) => e.failure,
          'failure',
          AppFailure.unauthorized,
        ),
      ),
    );
    expect(await login.hasSession(), isFalse);
  });

  group('confirming who it is', () {
    final fresh = {
      ..._tokens,
      'access_token': 'access-2',
      'refresh_token': 'refresh-2',
    };

    Future<RemoteLoginRepository> signedIn() async {
      browser.reply = _code;
      backend.answers.add((200, _tokens));
      final login = repository();
      await login.signIn();
      return login;
    }

    test('keeps the new session of the same person', () async {
      final login = await signedIn();
      backend.answers.addAll([
        (200, {'id': 'u1', 'displayName': 'Alex'}),
        (200, fresh),
        (200, {'id': 'u1', 'displayName': 'Alex'}),
        (204, ''),
      ]);
      expect(await login.confirmIdentity(), IdentityCheck.confirmed);
      expect(await SessionVault().readRefreshToken(), 'refresh-2');
      // The session before it does not stay in the list of devices.
      expect(backend.requests.last.method, 'DELETE');
      expect(backend.requests.last.headers['Authorization'], 'Bearer access-1');
    });

    test('ends the session of anybody else and keeps the old one', () async {
      final login = await signedIn();
      backend.answers.addAll([
        (200, {'id': 'u1', 'displayName': 'Alex'}),
        (200, fresh),
        (200, {'id': 'u2', 'displayName': 'Sam'}),
        (204, ''),
      ]);
      expect(await login.confirmIdentity(), IdentityCheck.otherAccount);
      expect(await SessionVault().readRefreshToken(), 'refresh-1');
      expect(backend.requests.last.method, 'DELETE');
      expect(backend.requests.last.headers['Authorization'], 'Bearer access-2');
    });

    test('changes nothing when the page is closed or fails', () async {
      final login = await signedIn();
      browser.reply = null;
      backend.answers.add((200, {'id': 'u1', 'displayName': 'Alex'}));
      expect(await login.confirmIdentity(), IdentityCheck.cancelled);

      browser.reply = _code;
      backend.answers.addAll([
        (200, {'id': 'u1', 'displayName': 'Alex'}),
        (200, fresh),
        (503, ''),
        (204, ''),
      ]);
      await expectLater(login.confirmIdentity(), throwsA(isA<AppException>()));
      expect(await SessionVault().readRefreshToken(), 'refresh-1');
      expect(backend.requests.last.headers['Authorization'], 'Bearer access-2');
    });
  });

  test('signing out ends the server session and forgets it', () async {
    browser.reply = _code;
    backend.answers.addAll([(200, _tokens), (204, '')]);
    final login = repository();
    await login.signIn();
    await login.signOut();
    expect(backend.requests.last.method, 'DELETE');
    expect(backend.requests.last.path, 'api/v1/sessions/current');
    expect(backend.requests.last.headers['Authorization'], 'Bearer access-1');
    expect(await login.hasSession(), isFalse);
  });

  test('signing out offline still forgets the session', () async {
    browser.reply = _code;
    backend.answers.addAll([(200, _tokens), (503, '')]);
    final login = repository();
    await login.signIn();
    await login.signOut();
    expect(await SessionVault().readRefreshToken(), isNull);
  });

  test('a new person from Apple or Google continues to sign-up', () async {
    browser.reply = (request) => Uri.parse(
      'com.wecan.app:/oauth/callback?registration_code=r1&provider=google'
      '&state=${request.queryParameters['state']}',
    );
    late SignUpNeeded request;
    try {
      await repository().signIn(provider: IdentityProvider.apple);
      fail('expected a hand-off');
    } on SignUpNeeded catch (error) {
      request = error;
    }
    expect(browser.opened!.queryParameters['provider'], 'apple');
    expect(request.handoff.code, 'r1');
    // The page's word wins: the person switched to Google there.
    expect(request.handoff.provider, IdentityProvider.google);
    // The verifier handed over is the one behind this request's challenge.
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(request.handoff.verifier)).bytes)
        .replaceAll('=', '');
    expect(challenge, browser.opened!.queryParameters['code_challenge']);
    expect(backend.requests, isEmpty);
    expect(await SessionVault().readRefreshToken(), isNull);
  });

  test('a sign-up code with another state is ignored', () async {
    browser.reply = (_) => Uri.parse(
      'com.wecan.app:/oauth/callback?registration_code=r1&state=forged',
    );
    await expectLater(repository().signIn(), throwsA(isA<AppException>()));
  });

  group('Forgot password on the sign-in page', () {
    test('hands over what was typed there, and redeems nothing', () async {
      browser.reply = (request) => Uri.parse(
        'com.wecan.app:/oauth/callback?password_reset=requested'
        '&state=${request.queryParameters['state']}'
        '&login_hint=%2B9779841234567',
      );
      await expectLater(
        repository().signIn(loginHint: 'alex@example.com'),
        throwsA(
          isA<PasswordResetRequested>().having(
            (r) => r.loginHint,
            'loginHint',
            '+9779841234567',
          ),
        ),
      );
      expect(backend.requests, isEmpty);
    });

    test('falls back to the hint the app sent', () async {
      browser.reply = (request) => Uri.parse(
        'com.wecan.app:/oauth/callback?password_reset=requested'
        '&state=${request.queryParameters['state']}',
      );
      await expectLater(
        repository().signIn(loginHint: 'alex@example.com'),
        throwsA(
          isA<PasswordResetRequested>().having(
            (r) => r.loginHint,
            'loginHint',
            'alex@example.com',
          ),
        ),
      );
    });

    test('drops a hint that could not have been typed', () async {
      browser.reply = (request) => Uri.parse(
        'com.wecan.app:/oauth/callback?password_reset=requested'
        '&state=${request.queryParameters['state']}'
        '&login_hint=${'a' * 300}',
      );
      await expectLater(
        repository().signIn(),
        throwsA(
          isA<PasswordResetRequested>().having(
            (r) => r.loginHint,
            'loginHint',
            isNull,
          ),
        ),
      );
    });

    test('ignores a hand-off whose state does not match', () async {
      browser.reply = (_) => Uri.parse(
        'com.wecan.app:/oauth/callback?password_reset=requested&state=forged',
      );
      await expectLater(
        repository().signIn(),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            AppFailure.unexpected,
          ),
        ),
      );
    });
  });
}
