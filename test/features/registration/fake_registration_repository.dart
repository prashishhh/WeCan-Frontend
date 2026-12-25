import 'dart:async';

import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/code_verification.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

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
  Future<CodeDelivery> resendCode({
    required String registrationId,
    required String idempotencyKey,
  }) async {
    resendKeys.add(idempotencyKey);
    return _next(resendResults) as CodeDelivery;
  }

  static Object _next(List<Object> queue) {
    final result = queue.removeAt(0);
    if (result is Exception) throw result;
    return result;
  }
}
