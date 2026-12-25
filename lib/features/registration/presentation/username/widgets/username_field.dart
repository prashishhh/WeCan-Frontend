import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';

/// The username text field: a fixed "@" in front, lower case only, and no
/// autocorrect, suggestions or capital first letter.
class UsernameField extends StatelessWidget {
  const UsernameField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.focusNode,
    this.hasError = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;

  /// Shown above the field.
  final String label;
  final String hint;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = theme.inputDecorationTheme.enabledBorder;
    final focused = theme.inputDecorationTheme.focusedBorder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.small),
        TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.none,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newUsername],
          style: theme.textTheme.bodyLarge,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
            const _LowerCase(),
            LengthLimitingTextInputFormatter(UsernameRules.maxLength),
          ],
          decoration: InputDecoration(
            hintText: hint,
            fillColor: scheme.surfaceContainerLowest,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.medium,
                right: AppSpacing.extraSmall,
              ),
              child: Text(
                '@',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(),
            // A problem colours the outline red, focused or not.
            enabledBorder: hasError && enabled is OutlineInputBorder
                ? enabled.copyWith(borderSide: BorderSide(color: scheme.error))
                : null,
            focusedBorder: hasError && focused is OutlineInputBorder
                ? focused.copyWith(
                    borderSide: BorderSide(color: scheme.error, width: 2),
                  )
                : null,
          ),
          onChanged: onChanged,
          onSubmitted: (_) => onSubmitted?.call(),
        ),
      ],
    );
  }
}

/// Turns typed or pasted capitals into lower case, as usernames are.
class _LowerCase extends TextInputFormatter {
  const _LowerCase();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toLowerCase());
}
