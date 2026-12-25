import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/step_indicator.dart';

/// The shared frame of each sign-up step: a round back button and the step
/// capsules on top, a large title and a short explanation, the step's own
/// [body], and the main action pinned to the bottom edge.
///
/// The bottom action rides above the keyboard, and the content scrolls when
/// the screen is short.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    required this.step,
    required this.totalSteps,
    required this.stepLabel,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.action,
    required this.backLabel,
    this.onBack,
    super.key,
  });

  /// The current step, counted from 1, and the number of steps.
  final int step;
  final int totalSteps;

  /// Screen-reader text for the capsules, such as "Step 2 of 4".
  final String stepLabel;
  final String title;
  final String subtitle;
  final Widget body;

  /// The main button, usually a full-width "Continue".
  final Widget action;

  /// Tooltip and screen-reader label of the back button.
  final String backLabel;

  /// Called by the back button. Without it the button is hidden.
  final VoidCallback? onBack;

  static const _maxContentWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainer,
      body: GestureDetector(
        // Tapping outside a field closes the keyboard, as on iPhone.
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenEdge,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 56,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (onBack != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _BackButton(
                                label: backLabel,
                                onPressed: onBack!,
                              ),
                            ),
                          StepIndicator(
                            current: step,
                            total: totalSteps,
                            semanticLabel: stepLabel,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.only(
                          top: AppSpacing.extraLarge,
                          bottom: AppSpacing.large,
                        ),
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.smallMedium),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.large),
                          body,
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.small,
                        bottom: AppSpacing.medium,
                      ),
                      child: action,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round, softly raised back button, as on iOS sheets.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        fixedSize: const Size.square(44),
        shape: const CircleBorder(),
        side: BorderSide.none,
        elevation: 2,
        shadowColor: scheme.shadow.withValues(alpha: 0.3),
      ),
      icon: const Icon(Icons.chevron_left_rounded, size: 28),
    );
  }
}
