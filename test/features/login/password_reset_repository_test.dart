import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/login/data/password_reset_api.dart';
import 'package:we_can/features/login/data/remote_password_reset_repository.dart';
import 'package:we_can/features/login/domain/reset_code_sent.dart';

/// Answers queued responses in order and records each request.
final class _Backend implements HttpClientAdapter {
  final answers = <(int, Object)>[];
  final requests = <RequestOptions>[];
  final bodies = <Map<String, Object?>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<Object?>? cancelFuture,
  ) async {
    requests.add(options);
    final raw = requestStream == null
        ? '{}'
        : utf8.decode(await requestStream.expand((c) => c).toList());
    bodies.add((jsonDecode(raw) as Map).cast<String, Object?>());
    final (status, body) = answers.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (status == 429) 'retry-after': ['42'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _sent = {
  'resetId': 'r1',
  'maskedDestination': '+977 98••••••67',
  'deliveryChannel': 'whatsapp',
  'nextStep': 'verifyOtp',
  'otpExpiresInSeconds': 600,
  'resendAvailableInSeconds': 60,
};

Map<String, Object> _problem(String code) => {'status': 400, 'code': code};

void main() {
  late _Backend backend;
  late RemotePasswordResetRepository repository;

  setUp(() {
    backend = _Backend();
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:5080/',
        contentType: Headers.jsonContentType,
      ),
    )..httpClientAdapter = backend;
    repository = RemotePasswordResetRepository(
      api: PasswordResetApi(ApiClient(dio)),
    );
  });

  Future<void> verified() async {
    backend.answers
      ..add((202, _sent))
      ..add((
        200,
        {
          'resetToken': 'secret-token',
          'tokenExpiresAt': '2027-01-01T00:10:00Z',
          'nextStep': 'setPassword',
        },
      ));
    final sent = await repository.start('+9779841234567');
    await repository.verifyCode(resetId: sent.resetId, code: '123456');
  }

  test('start sends the login and reads where the code went', () async {
    backend.answers.add((202, _sent));
    final sent = await repository.start('+9779841234567');

    expect(backend.requests.single.path, 'api/v1/password-reset/start');
    expect(backend.requests.single.method, 'POST');
    expect(backend.requests.single.headers['Authorization'], isNull);
    expect(backend.bodies.single, {'login': '+9779841234567'});
    expect(sent.resetId, 'r1');
    expect(sent.maskedDestination, '+977 98••••••67');
    expect(sent.channel, ResetChannel.whatsApp);
    expect(sent.codeLifetime, const Duration(minutes: 10));
    expect(sent.resendAfter, const Duration(minutes: 1));
    expect(sent.toString(), isNot(contains('r1')));
  });

  test('passes on the wait and the delivery problem', () async {
    backend.answers
      ..add((429, {'status': 429}))
      ..add((503, {'status': 503, 'code': 'delivery_unavailable'}));
    await expectLater(
      repository.start('a@b.com'),
      throwsA(
        isA<AppException>().having(
          (e) => e.retryAfter,
          'retryAfter',
          const Duration(seconds: 42),
        ),
      ),
    );
    await expectLater(
      repository.start('a@b.com'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          'delivery_unavailable',
        ),
      ),
    );
  });

  test('the code earns a token that only the new password uses', () async {
    await verified();
    expect(backend.bodies[1], {'resetId': 'r1', 'otp': '123456'});

    backend.answers.add((
      200,
      {'status': 'passwordChanged', 'nextStep': 'signIn'},
    ));
    await repository.setPassword('river stone lamp');
    expect(backend.requests.last.path, 'api/v1/password-reset/complete');
    expect(backend.bodies.last, {
      'resetToken': 'secret-token',
      'password': 'river stone lamp',
    });

    // The token is spent: a second try does not reach the server.
    await expectLater(
      repository.setPassword('river stone lamp'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          'invalid_or_expired_reset_token',
        ),
      ),
    );
    expect(backend.requests, hasLength(3));
  });

  test('a refused password keeps the token for another try', () async {
    await verified();
    backend.answers
      ..add((400, _problem('password_blocked')))
      ..add((200, {'status': 'passwordChanged', 'nextStep': 'signIn'}));
    await expectLater(
      repository.setPassword('password123456789'),
      throwsA(isA<AppException>()),
    );
    await repository.setPassword('river stone lamp');
    expect(backend.bodies.last['resetToken'], 'secret-token');
  });

  test('an expired token is dropped', () async {
    await verified();
    backend.answers.add((400, _problem('invalid_or_expired_reset_token')));
    await expectLater(
      repository.setPassword('river stone lamp'),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      repository.setPassword('river stone lamp'),
      throwsA(isA<AppException>()),
    );
    expect(backend.requests, hasLength(3));
  });
}
