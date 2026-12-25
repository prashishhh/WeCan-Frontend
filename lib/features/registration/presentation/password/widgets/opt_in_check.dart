import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A compact round tick with a label, for an optional choice such as
/// marketing email. The whole row toggles it.
class OptInCheck extends StatelessWidget {
  const OptInCheck({
    required this.label,
    required this.checked,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool checked;
  final VoidCallback onChanged;

  static const _size = 22.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = AppMotion.reduced(context)
        ? Duration.zero
        : AppMotion.fast;
    return Semantics(
      checked: checked,
      label: label,
      excludeSemantics: true,
      onTap: onChanged,
      child: InkWell(
        onTap: onChanged,
        borderRadius: BorderRadius.circular(AppSpacing.small),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
          child: Row(
            children: [
              AnimatedContainer(
                duration: duration,
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: checked ? scheme.primary : Colors.transparent,
                  border: Border.all(
                    color: checked ? scheme.primary : scheme.outline,
                    width: 1.5,
                  ),
                ),
                child: checked
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: scheme.onPrimary,
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.smallMedium),
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            ],
          ),
        ),
      ),
    );
  }
}
