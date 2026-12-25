import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/press_feedback.dart';

/// A titled row of tappable username suggestions, wrapping onto more lines
/// on narrow screens.
class SuggestionChips extends StatelessWidget {
  const SuggestionChips({
    required this.title,
    required this.suggestions,
    required this.onSelected,
    super.key,
  });

  final String title;
  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.smallMedium),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            for (final name in suggestions)
              _Chip(label: '@$name', onPressed: () => onSelected(name)),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatefulWidget {
  const _Chip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: PressFeedback(
          pressed: _pressed,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: scheme.surfaceContainerHighest,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.small + 2,
              ),
              child: Text(widget.label, style: theme.textTheme.labelLarge),
            ),
          ),
        ),
      ),
    );
  }
}
