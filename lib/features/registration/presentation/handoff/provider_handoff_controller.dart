import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the state of one hand-off from the sign-in page.
final providerHandoffControllerProvider = NotifierProvider.autoDispose
    .family<ProviderHandoffController, ProviderHandoffState, ProviderHandoff>(
      ProviderHandoffController.new,
    );

/// Why sign-up could not continue.
enum ProviderHandoffProblem {
  /// The code was used or passed its two minutes; only starting again helps.
  expired,

  /// Too many requests.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

final class ProviderHandoffState {
  const ProviderHandoffState({this.nextStep, this.problem});

  /// The step the server named, once the hand-off is accepted.
  final String? nextStep;
  final ProviderHandoffProblem? problem;
}

/// Exchanges the hand-off for a registration token as soon as it is watched.
final class ProviderHandoffController extends Notifier<ProviderHandoffState> {
  ProviderHandoffController(this.handoff);

  final ProviderHandoff handoff;

  @override
  ProviderHandoffState build() {
    Future.microtask(redeem);
    return const ProviderHandoffState();
  }

  Future<void> redeem() async {
    state = const ProviderHandoffState();
    try {
      final nextStep = await ref
          .read(registrationRepositoryProvider)
          .redeemProviderHandoff(handoff);
      if (!ref.mounted) return;
      ref
          .read(signUpOriginProvider.notifier)
          .startedWithProvider(handoff.provider);
      state = ProviderHandoffState(nextStep: nextStep);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = ProviderHandoffState(
        problem: switch (error.failure) {
          AppFailure.validation => ProviderHandoffProblem.expired,
          AppFailure.rateLimited => ProviderHandoffProblem.tooManyRequests,
          _ => ProviderHandoffProblem.connection,
        },
      );
    }
  }
}
