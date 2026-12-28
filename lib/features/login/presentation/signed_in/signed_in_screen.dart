import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';

/// A greeting and sign-out. It is home until the home page is connected to
/// the backend, and stands in for the profile behind the home page.
class SignedInScreen extends ConsumerStatefulWidget {
  const SignedInScreen({
    required this.onSignedOut,
    required this.onSessionEnded,
    this.onBack,
    super.key,
  });

  /// Called after signing out.
  final VoidCallback onSignedOut;

  /// Called when the server ended the session, for example after the
  /// device was signed out elsewhere.
  final VoidCallback onSessionEnded;

  /// Shows a back button. Null when this is the first screen.
  final VoidCallback? onBack;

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
              if (widget.onBack case final onBack?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: RoundIconButton(
                    icon: AppIcons.back,
                    label: strings.backLabel,
                    onTap: onBack,
                  ),
                ),
              const SizedBox(height: AppSpacing.extraLarge),
              Text(
                name == null
                    ? strings.homeGreeting
                    : strings.homeGreetingName(name),
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                widget.onBack == null
                    ? strings.homeComingSoon
                    : strings.comingSoonBody,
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
