import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/we_can_wordmark.dart';

/// Prototype of the first screen a brand-new user sees after the logo
/// animation: the landed logo above the "we can" wordmark, the legal line
/// and one Continue button.
///
/// The Continue button is ink (near-black) rather than the usual navy, as
/// in the design.
class GetStartedPrototype extends StatelessWidget {
  const GetStartedPrototype({
    required this.logo,
    required this.onContinue,
    super.key,
  });

  /// The animated logo's landing slot, from LoginIntro.
  final Widget logo;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final logoWidth = (MediaQuery.sizeOf(context).width * .54).clamp(
            180.0,
            260.0,
          );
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
                            children: [
                              logo,
                              // The wordmark adds 12 points of touch room above.
                              const SizedBox(height: AppSpacing.small),
                              WeCanWordmark(
                                width: logoWidth,
                                semanticLabel: 'We Can',
                              ),
                            ],
                          ),
                        ),
                        const _LegalLine(),
                        const SizedBox(height: AppSpacing.mediumLarge),
                        FilledButtonTheme(
                          data: FilledButtonThemeData(
                            style: theme.filledButtonTheme.style?.copyWith(
                              backgroundColor: const WidgetStatePropertyAll(
                                AppColors.ink,
                              ),
                              foregroundColor: const WidgetStatePropertyAll(
                                AppColors.white,
                              ),
                            ),
                          ),
                          child: WeCanButton(
                            label: 'Continue',
                            onPressed: onContinue,
                          ),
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

class _LegalLine extends StatefulWidget {
  const _LegalLine();

  @override
  State<_LegalLine> createState() => _LegalLineState();
}

class _LegalLineState extends State<_LegalLine> {
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _open('Privacy Policy');
  late final _terms = TapGestureRecognizer()
    ..onTap = () => _open('Terms of Service');

  void _open(String title) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$title is a placeholder.')));

  @override
  void dispose() {
    _privacy.dispose();
    _terms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final link = base?.copyWith(color: theme.colorScheme.onSurface);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'By tapping Continue, you agree to our\n'),
          TextSpan(text: 'Privacy Policy', style: link, recognizer: _privacy),
          const TextSpan(text: ' & '),
          TextSpan(text: 'Terms of Service', style: link, recognizer: _terms),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
