import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// A full screen that explains why something failed, with a retry when
/// that can help and a way back.
class FailureView extends StatelessWidget {
  const FailureView({
    required this.title,
    required this.message,
    required this.backLabel,
    required this.onBack,
    this.retryLabel,
    this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final String backLabel;
  final VoidCallback onBack;

  /// Label and action of the retry button. Without [onRetry], going back is
  /// the main action.
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final retry = onRetry;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenEdge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (retry != null) ...[
                WeCanButton(
                  label: retryLabel ?? '',
                  kind: WeCanButtonKind.dark,
                  onPressed: retry,
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              WeCanButton(
                label: backLabel,
                kind: retry == null
                    ? WeCanButtonKind.dark
                    : WeCanButtonKind.text,
                onPressed: onBack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
