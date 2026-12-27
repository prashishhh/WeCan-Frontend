import 'package:dio/dio.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';

/// Calls `/api/v1/registration`: start, verify-otp and resend-otp before
/// verification, and the username steps after it with the registration
/// token as a Bearer credential.
///
/// Every body is JSON. Failures arrive as [AppException] from
/// [ApiClient]; an answer that does not match the contract is reported as
/// [AppFailure.unexpected] without echoing what was received.
final class RegistrationApi {
  const RegistrationApi(this._client);

  final ApiClient _client;

  static const _base = 'api/v1/registration';
  static const _idempotencyHeader = 'Idempotency-Key';

  /// `POST /start`. Answers 202 with the code's delivery details.
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    final body = switch (channel) {
      RegistrationChannel.whatsApp => {
        'method': 'phone',
        'phoneNumber': destination,
      },
      RegistrationChannel.email => {'method': 'email', 'email': destination},
    };
    final data = await _client.request<Object?>(
      '$_base/start',
      method: 'POST',
      data: body,
      headers: {_idempotencyHeader: idempotencyKey},
    );
    return _codeDelivery(data);
  }

  /// `POST /verify-otp`. Answers 200 with the outcome and, for a new or
  /// resumed sign-up, the registration token.
  Future<VerifyOtpResponse> verifyOtp({
    required String registrationId,
    required String otp,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/verify-otp',
      method: 'POST',
      data: {'registrationId': registrationId, 'otp': otp},
    );
    return _verified(data);
  }

  /// `POST /provider-handoff` with the code from the sign-in page and the
  /// PKCE verifier of the same request. Answers 200 like a verified code.
  Future<VerifyOtpResponse> redeemProviderHandoff(
    ProviderHandoff handoff,
  ) async {
    final data = await _client.request<Object?>(
      '$_base/provider-handoff',
      method: 'POST',
      data: {
        'registrationCode': handoff.code,
        'codeVerifier': handoff.verifier,
      },
    );
    return _verified(data);
  }

  /// `POST /resend-otp`. Answers 202 in the same shape as [start].
  Future<CodeDelivery> resendOtp({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/resend-otp',
      method: 'POST',
      data: {'registrationId': registrationId},
      headers: {_idempotencyHeader: idempotencyKey},
    );
    return _codeDelivery(data);
  }

  /// `PUT /personal-details`. Answers 200 with the next step.
  Future<String> savePersonalDetails(
    String token,
    PersonalDetails details,
  ) async {
    final data = await _client.request<Object?>(
      '$_base/personal-details',
      method: 'PUT',
      data: {
        'fullName': details.fullName,
        'displayName': details.displayName,
        'dateOfBirth': details.dateOfBirthIso,
      },
      headers: _bearer(token),
    );
    final next = data is Map ? data['nextStep'] : null;
    if (next is! String) throw _malformed;
    return next;
  }

  /// `POST /username-suggestions` with no body.
  Future<List<String>> usernameSuggestions(String token) async {
    final data = await _client.request<Object?>(
      '$_base/username-suggestions',
      method: 'POST',
      headers: _bearer(token),
    );
    final list = data is Map ? data['suggestions'] : null;
    if (list is! List) throw _malformed;
    return [
      for (final item in list)
        if (item is String && item.isNotEmpty) item,
    ];
  }

  /// `GET /username-availability?username=`. A name the server refuses
  /// answers 400, which arrives as a validation [AppException].
  Future<({String username, bool available})> usernameAvailability(
    String token,
    String username, {
    CancelToken? cancelToken,
  }) async {
    final data = await _client.request<Object?>(
      '$_base/username-availability',
      queryParameters: {'username': username},
      headers: _bearer(token),
      cancelToken: cancelToken,
    );
    if (data is! Map) throw _malformed;
    final name = data['username'];
    final available = data['available'];
    if (name is! String || available is! bool) throw _malformed;
    return (username: name, available: available);
  }

  /// `PUT /username`. Answers 200 with the saved name and the next step.
  Future<String> saveUsername(String token, String username) async {
    final data = await _client.request<Object?>(
      '$_base/username',
      method: 'PUT',
      data: {'username': username},
      headers: _bearer(token),
    );
    final next = data is Map ? data['nextStep'] : null;
    if (next is! String) throw _malformed;
    return next;
  }

  /// `GET /progress`: the first unfinished step, the saved values and the
  /// policy documents. Documents of an unknown type or with an unsafe
  /// address are skipped.
  Future<RegistrationProgress> progress(String token) async {
    final data = await _client.request<Object?>(
      '$_base/progress',
      headers: _bearer(token),
    );
    if (data is! Map) throw _malformed;
    final next = data['nextStep'];
    final documents = data['documents'];
    if (next is! String || documents is! List) throw _malformed;
    final username = data['username'];
    return RegistrationProgress(
      nextStep: next,
      details: _details(data),
      username: username is String && username.isNotEmpty ? username : null,
      documents: [for (final item in documents) ?_document(item)],
    );
  }

  /// `PUT /consents` with every decision. Answers 200 with the next step.
  Future<String> saveConsents(
    String token,
    List<ConsentDecision> decisions,
  ) async {
    final data = await _client.request<Object?>(
      '$_base/consents',
      method: 'PUT',
      data: {
        'decisions': [
          for (final decision in decisions)
            {
              'documentId': decision.document.id,
              'version': decision.document.version,
              'action': decision.action.apiName,
            },
        ],
      },
      headers: _bearer(token),
    );
    final next = data is Map ? data['nextStep'] : null;
    if (next is! String) throw _malformed;
    return next;
  }

  /// `POST /complete` with the password, or an empty body after Apple or
  /// Google, where the server refuses one. Answers 201 once the account
  /// exists; no session or token is issued.
  Future<void> complete(String token, String? password) async {
    await _client.request<Object?>(
      '$_base/complete',
      method: 'POST',
      data: {'password': ?password},
      headers: _bearer(token),
    );
  }

  /// `POST /review` with the person's [explanation]. Answers 202, also
  /// when a request already waits.
  Future<void> requestReview(String token, String explanation) async {
    await _client.request<Object?>(
      '$_base/review',
      method: 'POST',
      data: {'explanation': explanation},
      headers: _bearer(token),
    );
  }

  /// The server saves the three values together, so a missing one means
  /// About you is not done.
  static PersonalDetails? _details(Map<Object?, Object?> data) {
    final fullName = data['fullName'];
    final displayName = data['displayName'];
    final date = data['dateOfBirth'];
    final birthDate = date is String ? DateTime.tryParse(date) : null;
    if (fullName is! String || displayName is! String || birthDate == null) {
      return null;
    }
    return PersonalDetails(
      fullName: fullName,
      displayName: displayName,
      dateOfBirth: DateTime.utc(birthDate.year, birthDate.month, birthDate.day),
    );
  }

  static RegistrationDocument? _document(Object? item) {
    if (item is! Map) return null;
    final id = item['documentId'];
    final version = item['version'];
    final url = item['documentUrl'];
    final type = switch (item['documentType']) {
      'terms' => DocumentType.terms,
      'privacy' => DocumentType.privacy,
      'marketing' => DocumentType.marketing,
      _ => null,
    };
    final action = switch (item['requiredAction']) {
      'accept' => ConsentAction.accept,
      'acknowledge' => ConsentAction.acknowledge,
      _ => null,
    };
    final uri = url is String ? Uri.tryParse(url) : null;
    if (id is! String ||
        version is! String ||
        type == null ||
        uri == null ||
        uri.scheme != 'https') {
      return null;
    }
    return RegistrationDocument(
      id: id,
      type: type,
      version: version,
      url: uri,
      requiredAction: action,
    );
  }

  static Map<String, String> _bearer(String token) => {
    'Authorization': 'Bearer $token',
  };

  static VerifyOtpResponse _verified(Object? data) {
    if (data is! Map) throw _malformed;
    final status = data['status'];
    final nextStep = data['nextStep'];
    if (status is! String || nextStep is! String) throw _malformed;
    final token = data['registrationToken'];
    final expires = data['tokenExpiresAt'];
    return VerifyOtpResponse(
      status: status,
      nextStep: nextStep,
      registrationToken: token is String && token.isNotEmpty ? token : null,
      tokenExpiresAt: expires is String ? DateTime.tryParse(expires) : null,
    );
  }

  static CodeDelivery _codeDelivery(Object? data) {
    if (data is! Map) throw _malformed;
    final id = data['registrationId'];
    final masked = data['maskedDestination'];
    final channel = switch (data['deliveryChannel']) {
      'whatsapp' => RegistrationChannel.whatsApp,
      'email' => RegistrationChannel.email,
      _ => null,
    };
    final expires = data['otpExpiresInSeconds'];
    final resend = data['resendAvailableInSeconds'];
    if (id is! String ||
        id.isEmpty ||
        masked is! String ||
        channel == null ||
        expires is! int ||
        resend is! int ||
        expires < 0 ||
        resend < 0) {
      throw _malformed;
    }
    return CodeDelivery(
      registrationId: id,
      maskedDestination: masked,
      channel: channel,
      codeLifetime: Duration(seconds: expires),
      resendAfter: Duration(seconds: resend),
    );
  }

  static const _malformed = AppException(AppFailure.unexpected);
}

/// The body of a successful `verify-otp` or `provider-handoff` answer.
final class VerifyOtpResponse {
  const VerifyOtpResponse({
    required this.status,
    required this.nextStep,
    this.registrationToken,
    this.tokenExpiresAt,
  });

  /// `verified`, `registrationPending` (resumed) or `accountExists`.
  final String status;
  final String nextStep;

  /// Bearer credential for the next sign-up steps, valid about 30 minutes.
  /// Never logged or shown.
  final String? registrationToken;
  final DateTime? tokenExpiresAt;

  /// Hides the token if this object is ever printed.
  @override
  String toString() => 'VerifyOtpResponse($status, $nextStep)';
}
