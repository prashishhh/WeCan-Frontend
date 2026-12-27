import 'dart:async';

import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';

CodeDelivery delivery({
  String id = 'reg-1',
  RegistrationChannel channel = RegistrationChannel.whatsApp,
  int expires = 300,
  int resend = 59,
}) => CodeDelivery(
  registrationId: id,
  maskedDestination: channel == RegistrationChannel.email
      ? 'a•••@b.com'
      : '+977 98•••••567',
  channel: channel,
  codeLifetime: Duration(seconds: expires),
  resendAfter: Duration(seconds: resend),
);

/// Answers each call with the next queued result: a value, or an error to
/// throw. Records the arguments it was called with.
final class FakeRegistrationRepository implements RegistrationRepository {
  final startResults = <Object>[];
  final verifyResults = <Object>[];
  final resendResults = <Object>[];
  final startKeys = <String>[];
  final verifiedCodes = <String>[];
  final resendKeys = <String>[];
  final suggestionResults = <Object>[];
  final checkResults = <Object>[];
  final saveResults = <Object>[];
  final checkedNames = <String>[];
  final savedNames = <String>[];
  final detailsResults = <Object>[];
  final savedDetails = <PersonalDetails>[];
  final documentResults = <Object>[];
  final consentResults = <Object>[];
  final completeResults = <Object>[];
  final savedDecisions = <List<ConsentDecision>>[];
  final passwords = <String?>[];
  final handoffResults = <Object>[];
  final handoffs = <ProviderHandoff>[];

  /// What an earlier visit saved, or null for a new sign-up.
  RegistrationProgress? savedProgress;
  final reviewResults = <Object>[];
  final explanations = <String>[];

  /// When set, verify waits for it, to observe the loading state.
  Completer<void>? verifyGate;

  @override
  Future<CodeDelivery> start({
    required String destination,
    required RegistrationChannel channel,
    required String idempotencyKey,
  }) async {
    startKeys.add(idempotencyKey);
    return _next(startResults) as CodeDelivery;
  }

  @override
  Future<CodeVerification> verifyCode({
    required String registrationId,
    required String code,
  }) async {
    verifiedCodes.add(code);
    await verifyGate?.future;
    return _next(verifyResults) as CodeVerification;
  }

  @override
  Future<String> redeemProviderHandoff(ProviderHandoff handoff) async {
    handoffs.add(handoff);
    return _next(handoffResults) as String;
  }

  @override
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    resendKeys.add(idempotencyKey);
    return _next(resendResults) as CodeDelivery;
  }

  @override
  Future<String> savePersonalDetails(PersonalDetails details) async {
    savedDetails.add(details);
    return _next(detailsResults) as String;
  }

  @override
  Future<List<String>> suggestUsernames() async =>
      _next(suggestionResults) as List<String>;

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) async {
    checkedNames.add(username);
    return _next(checkResults) as UsernameAvailability;
  }

  @override
  Future<String> saveUsername(String username) async {
    savedNames.add(username);
    return _next(saveResults) as String;
  }

  @override
  Future<RegistrationProgress> progress() async => RegistrationProgress(
    nextStep: 'personalDetails',
    details: savedProgress?.details,
    username: savedProgress?.username,
    documents: documentResults.isEmpty
        ? const []
        : _next(documentResults) as List<RegistrationDocument>,
  );

  @override
  Future<void> requestReview(String explanation) async {
    explanations.add(explanation);
    _next(reviewResults);
  }

  @override
  Future<String> saveConsents(List<ConsentDecision> decisions) async {
    savedDecisions.add(decisions);
    return _next(consentResults) as String;
  }

  @override
  Future<void> completeRegistration({String? password}) async {
    passwords.add(password);
    _next(completeResults);
  }

  static Object _next(List<Object> queue) {
    final result = queue.removeAt(0);
    if (result is Exception) throw result;
    return result;
  }
}
