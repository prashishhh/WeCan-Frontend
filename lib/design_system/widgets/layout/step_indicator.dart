import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// A row of short capsules showing how far a multi-step flow has come.
/// Finished and current steps are filled; the rest stay faint.
class StepIndicator extends StatelessWidget {
  const StepIndicator({
    required this.current,
    required this.total,
    required this.semanticLabel,
    super.key,
  }) : assert(current >= 1 && current <= total);

  /// The current step, counted from 1.
  final int current;
  final int total;

  /// Read by screen readers instead of the capsules, such as
  /// "Step 2 of 4".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.reduced(context)
        ? Duration.zero
        : AppMotion.fast;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var step = 1; step <= total; step++) ...[
            if (step > 1) const SizedBox(width: 4),
            AnimatedContainer(
              duration: duration,
              width: 20,
              height: 8,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: step <= current
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
