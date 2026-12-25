import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/data/registration_api.dart';
import 'package:we_can/features/registration/data/registration_vault.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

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
          nextStep: response.nextStep,
          resumed: response.status != 'verified',
        );
      default:
        throw const AppException(AppFailure.unexpected);
    }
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
}
