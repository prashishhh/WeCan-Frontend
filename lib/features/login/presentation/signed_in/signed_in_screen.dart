import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';

/// What a signed-in person sees until the home feature exists: a greeting
/// and sign-out. The home feature replaces it.
class SignedInScreen extends ConsumerStatefulWidget {
  const SignedInScreen({
    required this.onSignedOut,
    required this.onSessionEnded,
    super.key,
  });

  /// Called after signing out.
  final VoidCallback onSignedOut;

  /// Called when the server ended the session, for example after the
  /// device was signed out elsewhere.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<SignedInScreen> createState() => _SignedInScreenState();
}

class _SignedInScreenState extends ConsumerState<SignedInScreen> {
  var _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    await ref.read(loginRepositoryProvider).signOut();
    if (mounted) widget.onSignedOut();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentAccountProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = ref.watch(currentAccountProvider).value?.displayName;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenEdge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.extraLarge),
              Text(
                name == null
                    ? strings.homeGreeting
                    : strings.homeGreetingName(name),
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                strings.homeComingSoon,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              WeCanButton(
                label: strings.signOut,
                kind: WeCanButtonKind.tonal,
                loading: _signingOut,
                onPressed: _signOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
