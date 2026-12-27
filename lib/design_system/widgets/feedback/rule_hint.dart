import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// The line under a field that states its rule: grey with an empty circle
/// until the rule is [met], then green with a tick.
class RuleHint extends StatelessWidget {
  const RuleHint({required this.text, required this.met, super.key});

  final String text;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = met
        ? AppStatusColors.of(context).success
        : theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 14,
          color: color,
        ),
        const SizedBox(width: AppSpacing.small - 2),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
