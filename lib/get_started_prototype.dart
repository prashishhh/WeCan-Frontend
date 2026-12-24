import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Prototype of the first screen a brand-new user sees after the logo
/// animation. Deliberately still: the animation has just told the story, so
/// this screen only holds the landed logo, one line and two actions.
class GetStartedPrototype extends StatelessWidget {
  const GetStartedPrototype({
    required this.logo,
    required this.onCreateAccount,
    required this.onSignIn,
    super.key,
  });

  /// The animated logo's landing slot, from LoginIntro.
  final Widget logo;
  final VoidCallback onCreateAccount;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: theme.colorScheme.surfaceContainer,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenEdge,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              logo,
                              const SizedBox(height: AppSpacing.large),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Life happens around you.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        WeCanButton(
                          label: 'Create an account',
                          onPressed: onCreateAccount,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        WeCanButton(
                          label: 'I have an account',
                          kind: WeCanButtonKind.text,
                          onPressed: onSignIn,
                        ),
                        const SizedBox(height: AppSpacing.small),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
