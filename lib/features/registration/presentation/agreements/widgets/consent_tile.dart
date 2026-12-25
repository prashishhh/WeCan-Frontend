import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// One agreement row: a round tick, the statement, and a "Read" link that
/// opens the document. Tapping anywhere but the link toggles the tick.
class ConsentTile extends StatelessWidget {
  const ConsentTile({
    required this.title,
    required this.checked,
    required this.onChanged,
    required this.readLabel,
    required this.onRead,
    this.subtitle,
    super.key,
  });

  final String title;

  /// Small grey text under the title, such as "Required".
  final String? subtitle;
  final bool checked;
  final VoidCallback onChanged;
  final String readLabel;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = AppMotion.reduced(context)
        ? Duration.zero
        : AppMotion.fast;
    return Semantics(
      checked: checked,
      label: title,
      hint: subtitle,
      excludeSemantics: true,
      onTap: onChanged,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          side: BorderSide(color: checked ? scheme.primary : scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onChanged,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              AppSpacing.smallMedium,
              AppSpacing.small,
              AppSpacing.smallMedium,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: duration,
                  width: 24,
                  height: 24,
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
                          size: 16,
                          color: scheme.onPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.smallMedium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.bodyLarge),
                      if (subtitle case final text?)
                        Text(text, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                TextButton(onPressed: onRead, child: Text(readLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
