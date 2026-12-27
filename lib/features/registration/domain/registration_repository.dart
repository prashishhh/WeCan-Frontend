import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';

/// Starts a sign-up, checks its verification code and saves the steps
/// that follow.
///
/// Failures are thrown as `AppException`, whose `code` carries the
/// backend's stable error code, such as `invalid_or_expired_code`. The
/// steps after verification use the stored registration token; when it is
/// missing or expired they throw an unauthorized `AppException` and the
/// token is forgotten.
abstract interface class RegistrationRepository {
  /// Sends a code to [destination]: an E.164 mobile number for
  /// [RegistrationChannel.whatsApp], or an email address.
  ///
  /// [idempotencyKey] is new for each tap and reused only to retry it.
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  });

  /// Checks a six-digit [code]. On success the registration token for the
  /// next steps is stored securely before this returns.
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  });

  /// Continues the sign-up of a new person who used Apple or Google on the
  /// sign-in page. Stores the registration token like [verifyCode] and
  /// returns the next step the server names.
  Future<String> redeemProviderHandoff(ProviderHandoff handoff);

  /// Sends a fresh code to the same number or email; earlier codes stop
  /// working.
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  });

  /// Saves the full name, display name and date of birth, and returns the
  /// next step the server names, normally `username`.
  Future<String> savePersonalDetails(PersonalDetails details);

  /// Returns a few free usernames based on the saved name.
  Future<List<String>> suggestUsernames();

  /// Asks whether [username] is free. Completing [cancel] abandons the
  /// request, which then throws a cancelled `AppException`.
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  });

  /// Saves [username] and returns the next step the server names, normally
  /// `consents`.
  Future<String> saveUsername(String username);

  /// Returns what is saved of this sign-up, with the current policy
  /// documents to agree to.
  Future<RegistrationProgress> progress();

  /// Saves every decision at once, replacing any saved before, and returns
  /// the next step the server names, normally `complete`.
  Future<String> saveConsents(List<ConsentDecision> decisions);

  /// Creates the account with [password], or without one after Apple or
  /// Google, when the server refuses a password. Afterwards the registration
  /// token no longer works and the stored sign-up is forgotten.
  ///
  /// A `review_required` failure keeps the sign-up; its `reviewStatus` says
  /// whether [requestReview] helps.
  Future<void> completeRegistration({String? password});

  /// Asks the team to look at a sign-up the server holds back, with the
  /// person's [explanation].
  Future<void> requestReview(String explanation);
}
