import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A thin line with a short word in the middle, such as "or", separating
/// two groups of alternatives.
class OrDivider extends StatelessWidget {
  const OrDivider({required this.label, super.key});

  /// The word in the middle, already translated.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Text(label, style: theme.textTheme.bodySmall),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
