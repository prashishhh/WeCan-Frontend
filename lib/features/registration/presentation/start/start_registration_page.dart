import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_controller.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_screen.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';

/// Get started connected to the registration API: "Create account" sends
/// the first code, then [onCodeSent] opens Verify code.
class StartRegistrationPage extends ConsumerWidget {
  const StartRegistrationPage({
    required this.onCodeSent,
    required this.onSignIn,
    required this.onProvider,
    super.key,
  });

  final void Function(VerifyCodeArgs args) onCodeSent;
  final void Function(String loginHint) onSignIn;
  final void Function(IdentityProvider provider) onProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(startRegistrationControllerProvider);
    final controller = ref.read(startRegistrationControllerProvider.notifier);
    return StartRegistrationScreen(
      sending: state.sending,
      sendError: state.problem?.message(AppLocalizations.of(context)),
      onInputChanged: controller.clearProblem,
      onCreateAccount: (destination, channel) async {
        final delivery = await controller.createAccount(destination, channel);
        if (delivery == null || !context.mounted) return;
        ref.read(signUpOriginProvider.notifier).startedWithContact(destination);
        onCodeSent(
          VerifyCodeArgs(delivery: delivery, destination: destination),
        );
      },
      onSignIn: onSignIn,
      onProvider: onProvider,
    );
  }
}
