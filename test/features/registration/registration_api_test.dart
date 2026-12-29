import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/registration/data/registration_api.dart';
import 'package:we_can/features/registration/data/registration_vault.dart';
import 'package:we_can/features/registration/data/remote_registration_repository.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';

/// Answers with a fixed response and records the request.
final class _Backend implements HttpClientAdapter {
  _Backend(this.status, this.body, {this.headers = const {}});

  final int status;
  final Object body;
  final Map<String, List<String>> headers;

  /// The answer to `GET progress` after another call, when it matters.
  Object? progress;
  late RequestOptions request;
  Object? sentBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<Object?>? cancelFuture,
  ) async {
    if (progress case final saved? when options.path.endsWith('/progress')) {
      expect(options.headers['Authorization'], 'Bearer secret-token');
      return ResponseBody.fromString(
        jsonEncode(saved),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    request = options;
    if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();
      sentBody = jsonDecode(utf8.decode(bytes));
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [
          status >= 400 ? 'application/problem+json' : Headers.jsonContentType,
        ],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

RegistrationApi _api(_Backend backend) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://127.0.0.1:5080/',
      contentType: Headers.jsonContentType,
    ),
  )..httpClientAdapter = backend;
  return RegistrationApi(ApiClient(dio));
}

const _codeSent = {
  'registrationId': 'reg-1',
  'maskedDestination': '+977 98•••••567',
  'deliveryChannel': 'whatsapp',
  'nextStep': 'verifyOtp',
  'otpExpiresInSeconds': 300,
  'resendAvailableInSeconds': 60,
};

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('start posts the phone method with an idempotency key', () async {
    final backend = _Backend(202, _codeSent);
    final delivery = await _api(backend).start(
      destination: '+9779841234567',
      channel: RegistrationChannel.whatsApp,
      idempotencyKey: 'key-1',
    );
    expect(backend.request.method, 'POST');
    expect(backend.request.path, 'api/v1/registration/start');
    expect(backend.request.headers['Idempotency-Key'], 'key-1');
    expect(backend.sentBody, {
      'method': 'phone',
      'phoneNumber': '+9779841234567',
    });
    expect(delivery.registrationId, 'reg-1');
    expect(delivery.channel, RegistrationChannel.whatsApp);
    expect(delivery.codeLifetime, const Duration(minutes: 5));
    expect(delivery.resendAfter, const Duration(seconds: 60));
  });

  test('start posts the email method', () async {
    final backend = _Backend(202, {..._codeSent, 'deliveryChannel': 'email'});
    final delivery = await _api(backend).start(
      destination: 'a@b.com',
      channel: RegistrationChannel.email,
      idempotencyKey: 'key-2',
    );
    expect(backend.sentBody, {'method': 'email', 'email': 'a@b.com'});
    expect(delivery.channel, RegistrationChannel.email);
  });

  test('a refusal names its field, and never repeats a value', () async {
    Future<String?> fieldOf(Object field) async {
      final backend = _Backend(400, {'code': 'invalid_input', 'field': field});
      try {
        await _api(backend).start(
          destination: 'a@b.com',
          channel: RegistrationChannel.email,
          idempotencyKey: 'k',
        );
      } on AppException catch (error) {
        return error.field;
      }
      return null;
    }

    expect(await fieldOf('meetingPlace'), 'meetingPlace');
    expect(await fieldOf('a@b.com is taken'), isNull);
    expect(await fieldOf(7), isNull);
  });

  test('an answer outside the contract is unexpected', () async {
    final backend = _Backend(202, {'registrationId': 'reg-1'});
    await expectLater(
      _api(backend).start(
        destination: 'a@b.com',
        channel: RegistrationChannel.email,
        idempotencyKey: 'k',
      ),
      throwsA(
        isA<AppException>().having(
          (e) => e.failure,
          'failure',
          AppFailure.unexpected,
        ),
      ),
    );
  });

  test('errors keep the problem code and Retry-After only', () async {
    final backend = _Backend(
      429,
      {'title': 'Too many', 'detail': 'private text'},
      headers: {
        'retry-after': ['17'],
      },
    );
    await expectLater(
      _api(backend).verifyOtp(registrationId: 'reg-1', otp: '123456'),
      throwsA(
        isA<AppException>()
            .having((e) => e.failure, 'failure', AppFailure.rateLimited)
            .having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 17),
            )
            .having((e) => e.toString(), 'text', isNot(contains('private'))),
      ),
    );

    final wrong = _Backend(400, {'code': 'invalid_or_expired_code'});
    await expectLater(
      _api(wrong).verifyOtp(registrationId: 'reg-1', otp: '000000'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          'invalid_or_expired_code',
        ),
      ),
    );
  });

  test(
    'a verified code stores the token, which never reaches the screens',
    () async {
      final backend = _Backend(200, {
        'status': 'verified',
        'nextStep': 'personalDetails',
        'registrationToken': 'secret-token',
        'tokenExpiresAt': '2027-01-01T10:32:00Z',
        'draftExpiresAt': '2027-01-02T10:00:00Z',
      })..progress = {'nextStep': 'username', 'documents': <Object>[]};
      final vault = RegistrationVault();
      final repository = RemoteRegistrationRepository(_api(backend), vault);
      final result = await repository.verifyCode(
        registrationId: 'reg-1',
        code: '012345',
      );
      expect(backend.sentBody, {'registrationId': 'reg-1', 'otp': '012345'});
      expect(result, isA<CodeVerified>());
      expect((result as CodeVerified).nextStep, 'personalDetails');
      expect(result.resumed, isFalse);
      expect(await vault.readRegistrationToken(), 'secret-token');
    },
  );

  test('a resumed sign-up and an existing account are told apart', () async {
    final resumed = RemoteRegistrationRepository(
      _api(
        _Backend(200, {
          'status': 'registrationPending',
          'nextStep': 'resumeRegistration',
          'registrationToken': 't',
        }),
      ),
      RegistrationVault(),
    );
    final result = await resumed.verifyCode(registrationId: 'r', code: '1');
    expect((result as CodeVerified).resumed, isTrue);

    final exists = RemoteRegistrationRepository(
      _api(_Backend(200, {'status': 'accountExists', 'nextStep': 'signIn'})),
      RegistrationVault(),
    );
    expect(
      await exists.verifyCode(registrationId: 'r', code: '1'),
      isA<AccountAlreadyExists>(),
    );
  });

  test(
    'start keeps the registration id; an expired one is forgotten',
    () async {
      final vault = RegistrationVault();
      await RemoteRegistrationRepository(
        _api(_Backend(202, _codeSent)),
        vault,
      ).start(
        destination: 'a@b.com',
        channel: RegistrationChannel.email,
        idempotencyKey: 'k',
      );
      expect(await vault.readRegistrationId(), 'reg-1');

      final expired = RemoteRegistrationRepository(
        _api(_Backend(400, {'code': 'registration_expired'})),
        vault,
      );
      await expectLater(
        expired.resendCode(registrationId: 'reg-1', idempotencyKey: 'k2'),
        throwsA(isA<AppException>()),
      );
      expect(await vault.readRegistrationId(), isNull);
    },
  );

  test('idempotency keys are random version 4 UUIDs', () {
    final format = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final keys = {for (var i = 0; i < 50; i++) newIdempotencyKey()};
    expect(keys, hasLength(50));
    expect(keys.every(format.hasMatch), isTrue);
  });

  test('username steps send the token as a Bearer credential', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.tokenKey: 'secret-token',
    });
    final backend = _Backend(200, {
      'suggestions': ['alex', 'alex.m'],
    });
    final repository = RemoteRegistrationRepository(
      _api(backend),
      RegistrationVault(),
    );
    expect(await repository.suggestUsernames(), ['alex', 'alex.m']);
    expect(backend.request.method, 'POST');
    expect(backend.request.path, 'api/v1/registration/username-suggestions');
    expect(backend.request.headers['Authorization'], 'Bearer secret-token');

    final check = _Backend(200, {'username': 'alex', 'available': false});
    expect(
      await RemoteRegistrationRepository(
        _api(check),
        RegistrationVault(),
      ).checkUsername('alex'),
      UsernameAvailability.taken,
    );
    expect(check.request.queryParameters, {'username': 'alex'});

    final refused = _Backend(400, {'code': 'name_not_allowed'});
    expect(
      await RemoteRegistrationRepository(
        _api(refused),
        RegistrationVault(),
      ).checkUsername('wecan'),
      UsernameAvailability.notAllowed,
    );

    final save = _Backend(200, {'username': 'alex', 'nextStep': 'consents'});
    expect(
      await RemoteRegistrationRepository(
        _api(save),
        RegistrationVault(),
      ).saveUsername('alex'),
      'consents',
    );
    expect(save.request.method, 'PUT');
    expect(save.sentBody, {'username': 'alex'});
  });

  test('an expired registration token is forgotten', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.tokenKey: 'old-token',
    });
    final vault = RegistrationVault();
    final repository = RemoteRegistrationRepository(
      _api(_Backend(401, {'code': 'verification_required'})),
      vault,
    );
    await expectLater(
      repository.suggestUsernames(),
      throwsA(
        isA<AppException>().having(
          (e) => e.failure,
          'failure',
          AppFailure.unauthorized,
        ),
      ),
    );
    expect(await vault.readRegistrationToken(), isNull);
    // Without a token nothing is sent.
    await expectLater(
      repository.saveUsername('alex'),
      throwsA(isA<AppException>()),
    );
  });

  test('personal details are sent as the API expects', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.tokenKey: 'secret-token',
    });
    final backend = _Backend(200, {
      'savedStep': 'personalDetails',
      'nextStep': 'username',
    });
    final next =
        await RemoteRegistrationRepository(
          _api(backend),
          RegistrationVault(),
        ).savePersonalDetails(
          PersonalDetails(
            fullName: 'Test Applicant',
            displayName: 'Sky',
            dateOfBirth: DateTime.utc(2000, 2, 29),
          ),
        );
    expect(next, 'username');
    expect(backend.request.method, 'PUT');
    expect(backend.request.path, 'api/v1/registration/personal-details');
    expect(backend.sentBody, {
      'fullName': 'Test Applicant',
      'displayName': 'Sky',
      'dateOfBirth': '2000-02-29',
    });
  });

  test('an age refusal forgets the whole sign-up', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.registrationIdKey: 'reg-1',
      RegistrationVault.tokenKey: 'secret-token',
    });
    final vault = RegistrationVault();
    await expectLater(
      RemoteRegistrationRepository(
        _api(_Backend(400, {'code': 'age_ineligible'})),
        vault,
      ).savePersonalDetails(
        PersonalDetails(
          fullName: 'A',
          displayName: 'B',
          dateOfBirth: DateTime.utc(2015),
        ),
      ),
      throwsA(isA<AppException>()),
    );
    expect(await vault.readRegistrationId(), isNull);
    expect(await vault.readRegistrationToken(), isNull);
  });

  test('agreements are read from progress and saved in full', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.tokenKey: 'secret-token',
    });
    final backend = _Backend(200, {
      'nextStep': 'consents',
      'fullName': 'Alex Morgan',
      'displayName': 'Alex',
      'dateOfBirth': '2000-02-29',
      'username': 'alex.morgan',
      'documents': [
        {
          'documentId': 'd1',
          'documentType': 'terms',
          'version': '3',
          'documentUrl': 'https://we-can.test/terms',
          'requiredAction': 'accept',
        },
        {
          'documentId': 'd2',
          'documentType': 'marketing',
          'version': '1',
          'documentUrl': 'https://we-can.test/m',
          'requiredAction': null,
        },
        // Skipped: not HTTPS.
        {
          'documentId': 'd3',
          'documentType': 'privacy',
          'version': '1',
          'documentUrl': 'http://we-can.test/p',
          'requiredAction': 'acknowledge',
        },
      ],
    });
    final progress = await RemoteRegistrationRepository(
      _api(backend),
      RegistrationVault(),
    ).progress();
    final documents = progress.documents;
    expect(backend.request.path, 'api/v1/registration/progress');
    expect(progress.nextStep, 'consents');
    expect(progress.details?.fullName, 'Alex Morgan');
    expect(progress.details?.dateOfBirthIso, '2000-02-29');
    expect(progress.username, 'alex.morgan');
    expect(progress.toString(), isNot(contains('lex')));
    expect([for (final d in documents) d.id], ['d1', 'd2']);
    expect(documents.first.required, isTrue);
    expect(documents.last.required, isFalse);

    final save = _Backend(200, {
      'decisions': <Object>[],
      'nextStep': 'complete',
    });
    final next =
        await RemoteRegistrationRepository(
          _api(save),
          RegistrationVault(),
        ).saveConsents([
          ConsentDecision(documents.first, ConsentAction.accept),
          ConsentDecision(documents.last, ConsentAction.decline),
        ]);
    expect(next, 'complete');
    expect(save.sentBody, {
      'decisions': [
        {'documentId': 'd1', 'version': '3', 'action': 'accept'},
        {'documentId': 'd2', 'version': '1', 'action': 'decline'},
      ],
    });
  });

  test('a resumed sign-up without readable progress opens About you', () async {
    final result = await RemoteRegistrationRepository(
      _api(
        _Backend(200, {
          'status': 'registrationPending',
          'nextStep': 'resumeRegistration',
          'registrationToken': 'secret-token',
        })..progress = {'unexpected': true},
      ),
      RegistrationVault(),
    ).verifyCode(registrationId: 'r', code: '123456');
    expect((result as CodeVerified).nextStep, 'personalDetails');
  });

  test('a held sign-up is kept, and the team can be asked', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.tokenKey: 'secret-token',
    });
    final vault = RegistrationVault();
    await expectLater(
      RemoteRegistrationRepository(
        _api(
          _Backend(409, {'code': 'review_required', 'reviewStatus': 'none'}),
        ),
        vault,
      ).completeRegistration(password: 'river stone lamp'),
      throwsA(
        isA<AppException>()
            .having((e) => e.code, 'code', 'review_required')
            .having((e) => e.reviewStatus, 'reviewStatus', 'none'),
      ),
    );
    expect(await vault.readRegistrationToken(), 'secret-token');

    final backend = _Backend(202, <String, Object>{});
    await RemoteRegistrationRepository(
      _api(backend),
      vault,
    ).requestReview('Hello');
    expect(backend.request.method, 'POST');
    expect(backend.request.path, 'api/v1/registration/review');
    expect(backend.request.headers['Authorization'], 'Bearer secret-token');
    expect(backend.sentBody, {'explanation': 'Hello'});
  });

  test('completing the account forgets the sign-up', () async {
    FlutterSecureStorage.setMockInitialValues({
      RegistrationVault.registrationIdKey: 'reg-1',
      RegistrationVault.tokenKey: 'secret-token',
    });
    final backend = _Backend(201, {'status': 'active', 'nextStep': 'signIn'});
    final vault = RegistrationVault();
    await RemoteRegistrationRepository(
      _api(backend),
      vault,
    ).completeRegistration(password: 'river stone lamp');
    expect(backend.request.path, 'api/v1/registration/complete');
    expect(backend.sentBody, {'password': 'river stone lamp'});
    expect(await vault.readRegistrationToken(), isNull);
    expect(await vault.readRegistrationId(), isNull);
  });

  group('A new person from Apple or Google', () {
    const handoff = ProviderHandoff(code: 'r1', verifier: 'v1');

    test('swaps the code and verifier for a stored token', () async {
      FlutterSecureStorage.setMockInitialValues({
        RegistrationVault.registrationIdKey: 'older-sign-up',
      });
      final backend = _Backend(200, {
        'status': 'verified',
        'nextStep': 'resumeRegistration',
        'registrationToken': 'secret-token',
        'tokenExpiresAt': '2027-01-01T10:32:00Z',
        'draftExpiresAt': '2027-01-02T10:00:00Z',
      })..progress = {'nextStep': 'username', 'documents': <Object>[]};
      final vault = RegistrationVault();
      final next = await RemoteRegistrationRepository(
        _api(backend),
        vault,
      ).redeemProviderHandoff(handoff);
      expect(backend.request.path, 'api/v1/registration/provider-handoff');
      expect(backend.request.headers, isNot(contains('Authorization')));
      expect(backend.sentBody, {
        'registrationCode': 'r1',
        'codeVerifier': 'v1',
      });
      expect(next, 'username');
      expect(await vault.readRegistrationToken(), 'secret-token');
      expect(await vault.readRegistrationId(), isNull);
      expect(handoff.toString(), isNot(contains('v1')));
    });

    test('a refused code stores nothing', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final vault = RegistrationVault();
      await expectLater(
        RemoteRegistrationRepository(
          _api(_Backend(400, {'code': 'invalid_or_expired_code'})),
          vault,
        ).redeemProviderHandoff(handoff),
        throwsA(isA<AppException>()),
      );
      expect(await vault.readRegistrationToken(), isNull);
    });

    test('completes with an empty body, never a null password', () async {
      FlutterSecureStorage.setMockInitialValues({
        RegistrationVault.tokenKey: 'secret-token',
      });
      final backend = _Backend(201, {'status': 'active', 'nextStep': 'signIn'});
      await RemoteRegistrationRepository(
        _api(backend),
        RegistrationVault(),
      ).completeRegistration();
      expect(backend.sentBody, isEmpty);
    });
  });
}
