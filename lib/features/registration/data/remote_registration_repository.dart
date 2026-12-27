import 'package:dio/dio.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/data/registration_api.dart';
import 'package:we_can/features/registration/data/registration_vault.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';

/// Registration through the backend, with its identifiers kept in secure
/// storage so the screens never handle the registration token.
final class RemoteRegistrationRepository implements RegistrationRepository {
  RemoteRegistrationRepository(this._api, this._vault);

  final RegistrationApi _api;
  final RegistrationVault _vault;

  @override
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    final delivery = await _api.start(
      destination: destination,
      channel: channel,
      idempotencyKey: idempotencyKey,
    );
    await _vault.saveRegistrationId(delivery.registrationId);
    return delivery;
  }

  @override
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  }) async {
    final response = await _api.verifyOtp(
      registrationId: registrationId,
      otp: code,
    );
    switch (response.status) {
      case 'accountExists':
        return const AccountAlreadyExists();
      case 'verified' || 'registrationPending' || 'resumed':
        final token = response.registrationToken;
        if (token == null) throw const AppException(AppFailure.unexpected);
        await _vault.saveRegistrationToken(token, response.tokenExpiresAt);
        return CodeVerified(
          nextStep: await _firstStep(response.nextStep),
          resumed: response.status != 'verified',
        );
      default:
        throw const AppException(AppFailure.unexpected);
    }
  }

  @override
  Future<String> redeemProviderHandoff(ProviderHandoff handoff) async {
    final response = await _api.redeemProviderHandoff(handoff);
    final token = response.registrationToken;
    if (token == null) throw const AppException(AppFailure.unexpected);
    // Drops the identifier of any earlier sign-up by phone or email.
    await _vault.clear();
    await _vault.saveRegistrationToken(token, response.tokenExpiresAt);
    return _firstStep(response.nextStep);
  }

  @override
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    try {
      return await _api.resendOtp(
        registrationId: registrationId,
        idempotencyKey: idempotencyKey,
      );
    } on AppException catch (error) {
      if (error.code == 'registration_expired') await _vault.clear();
      rethrow;
    }
  }

  @override
  Future<String> savePersonalDetails(PersonalDetails details) async {
    try {
      return await _withToken(
        (token) => _api.savePersonalDetails(token, details),
      );
    } on AppException catch (error) {
      // The server closed this sign-up for good; nothing of it is kept.
      if (error.code == 'age_ineligible') await _vault.clear();
      rethrow;
    }
  }

  @override
  Future<List<String>> suggestUsernames() =>
      _withToken(_api.usernameSuggestions);

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) {
    final cancelToken = CancelToken();
    cancel?.then((_) => cancelToken.cancel());
    return _withToken((token) async {
      try {
        final result = await _api.usernameAvailability(
          token,
          username,
          cancelToken: cancelToken,
        );
        return result.available
            ? UsernameAvailability.available
            : UsernameAvailability.taken;
      } on AppException catch (error) {
        // 400: the name breaks a rule, is reserved or is not allowed.
        if (error.failure == AppFailure.validation) {
          return UsernameAvailability.notAllowed;
        }
        rethrow;
      }
    });
  }

  @override
  Future<String> saveUsername(String username) =>
      _withToken((token) => _api.saveUsername(token, username));

  @override
  Future<RegistrationProgress> progress() => _withToken(_api.progress);

  @override
  Future<String> saveConsents(List<ConsentDecision> decisions) =>
      _withToken((token) => _api.saveConsents(token, decisions));

  @override
  Future<void> completeRegistration({String? password}) async {
    await _withToken((token) => _api.complete(token, password));
    // The draft and its token are gone on the server; forget them here too.
    await _vault.clear();
  }

  @override
  Future<void> requestReview(String explanation) =>
      _withToken((token) => _api.requestReview(token, explanation));

  /// Turns `resumeRegistration` into the first unfinished step, read from
  /// the progress. The credential is already stored, so a failure here opens
  /// About you, and saving that names the step after it.
  Future<String> _firstStep(String nextStep) async {
    if (nextStep != 'resumeRegistration') return nextStep;
    try {
      return (await progress()).nextStep;
    } on AppException {
      return 'personalDetails';
    }
  }

  /// Runs [call] with the stored registration token. A missing token, or a
  /// 401 from the server, forgets the token and reports unauthorized.
  Future<T> _withToken<T>(Future<T> Function(String token) call) async {
    final token = await _vault.readRegistrationToken();
    if (token == null) {
      throw const AppException(AppFailure.unauthorized);
    }
    try {
      return await call(token);
    } on AppException catch (error) {
      if (error.failure == AppFailure.unauthorized) {
        await _vault.clearRegistrationToken();
      }
      rethrow;
    }
  }
}
