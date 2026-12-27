import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/feedback/failure_view.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/presentation/handoff/provider_handoff_controller.dart';

/// Bridges the sign-in page and sign-up for a new person who used Apple or
/// Google: it shows a short wait, then the first sign-up step opens.
class ProviderHandoffScreen extends ConsumerWidget {
  const ProviderHandoffScreen({
    required this.handoff,
    required this.onContinue,
    required this.onBack,
    super.key,
  });

  final ProviderHandoff handoff;

  /// Called with the step the server named.
  final void Function(String nextStep) onContinue;

  /// Called to start again after a failure.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = providerHandoffControllerProvider(handoff);
    ref.listen(provider, (_, next) {
      if (next.nextStep case final step?) onContinue(step);
    });
    final state = ref.watch(provider);
    final strings = AppLocalizations.of(context);
    final problem = state.problem;

    if (problem == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        body: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            semanticsLabel: strings.continuingSignUp,
          ),
        ),
      );
    }
    return FailureView(
      title: strings.signUpFailedTitle,
      message: switch (problem) {
        ProviderHandoffProblem.expired => strings.providerSignUpExpired,
        ProviderHandoffProblem.tooManyRequests => strings.tooManyAttempts,
        ProviderHandoffProblem.connection => strings.connectionProblem,
      },
      retryLabel: strings.tryAgain,
      onRetry: problem == ProviderHandoffProblem.expired
          ? null
          : ref.read(provider.notifier).redeem,
      backLabel: strings.backLabel,
      onBack: onBack,
    );
  }
}
