import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// The kind of message under the username field, which sets its colour
/// and icon.
enum StatusTone { neutral, checking, success, error }

/// One line under the username field: a spinner while checking, a green
/// tick when free, a red mark for a problem. Screen readers hear each new
/// message.
class UsernameStatusLine extends StatelessWidget {
  const UsernameStatusLine({required this.text, required this.tone, super.key});

  final String? text;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = switch (tone) {
      StatusTone.success => AppStatusColors.of(context).success,
      StatusTone.error => scheme.error,
      StatusTone.neutral || StatusTone.checking => scheme.onSurfaceVariant,
    };
    final message = text;
    return ConstrainedBox(
      // One line is always reserved, so nothing below jumps.
      constraints: const BoxConstraints(minHeight: 20),
      child: message == null
          ? const SizedBox.shrink()
          : Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 14,
                    child: switch (tone) {
                      StatusTone.checking => CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: color,
                      ),
                      StatusTone.success => Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: color,
                      ),
                      StatusTone.error => Icon(
                        Icons.error_rounded,
                        size: 14,
                        color: color,
                      ),
                      StatusTone.neutral => const SizedBox.shrink(),
                    },
                  ),
                  const SizedBox(width: AppSpacing.small - 2),
                  Expanded(
                    child: Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
