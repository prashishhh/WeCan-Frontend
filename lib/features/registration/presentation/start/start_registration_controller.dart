import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/registration/domain/code_delivery.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/presentation/registration_problem.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the state of "Create account" on the Get started screen.
final startRegistrationControllerProvider =
    NotifierProvider.autoDispose<
      StartRegistrationController,
      StartRegistrationState
    >(StartRegistrationController.new);

/// Whether a code is being sent, and why the last attempt failed.
final class StartRegistrationState {
  const StartRegistrationState({this.sending = false, this.problem});

  final bool sending;
  final RegistrationProblem? problem;
}

/// Sends the first verification code when "Create account" is tapped.
///
/// Each tap gets a new idempotency key. When a tap fails in a way that may
/// not have reached the server (no connection, timeout or server error),
/// the key is kept, so tapping again for the same number or email counts as
/// a retry and cannot send a second code.
final class StartRegistrationController
    extends Notifier<StartRegistrationState> {
  /// How often to wait and retry while the server reports the same tap as
  /// still in progress.
  static const _inProgressRetries = 3;

  ({String destination, String key})? _retry;

  @override
  StartRegistrationState build() => const StartRegistrationState();

  /// Sends a code to [destination] and returns where it went, or null when
  /// it failed; the failure is then in [state].
  Future<CodeDelivery?> createAccount(
    String destination,
    RegistrationChannel channel,
  ) async {
    if (state.sending) return null;
    final retry = _retry;
    final key = retry != null && retry.destination == destination
        ? retry.key
        : newIdempotencyKey();
    state = const StartRegistrationState(sending: true);
    final repository = ref.read(registrationRepositoryProvider);
    for (var attempt = 0; ; attempt++) {
      try {
        final delivery = await repository.start(
          destination: destination,
          channel: channel,
          idempotencyKey: key,
        );
        if (!ref.mounted) return null;
        _retry = null;
        state = const StartRegistrationState();
        return delivery;
      } on AppException catch (error) {
        if (!ref.mounted) return null;
        if (error.code == 'request_in_progress' &&
            attempt < _inProgressRetries) {
          await Future<void>.delayed(
            error.retryAfter ?? const Duration(seconds: 1),
          );
          if (!ref.mounted) return null;
          continue;
        }
        _retry = _mayHaveReachedServer(error)
            ? (destination: destination, key: key)
            : null;
        state = StartRegistrationState(
          problem: RegistrationProblem.forSend(error),
        );
        return null;
      }
    }
  }

  /// Forgets the last failure once the input changes.
  void clearProblem() {
    if (state.problem != null) state = const StartRegistrationState();
  }

  static bool _mayHaveReachedServer(AppException error) {
    final status = error.statusCode;
    return status == null || status >= 500 || status == 409;
  }
}
