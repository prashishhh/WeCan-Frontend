import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// Apple-style text field: a small label above a plain rounded field, with
/// helper or error text below. The label, field and messages share one left
/// edge, as on the sign-up screens.
class WeCanTextField extends StatelessWidget {
  const WeCanTextField({
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.obscureText = false,
    this.autocorrect = true,
    this.minLines,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;

  /// Small grey text under the field, replaced by [error] when set.
  final String? helper;
  final String? error;
  final bool enabled;
  final bool obscureText;
  final bool autocorrect;

  /// The field's height in lines; it grows from [minLines] to [maxLines].
  final int? minLines;
  final int? maxLines;
  final TextCapitalization textCapitalization;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final note = error ?? helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          obscureText: obscureText,
          autocorrect: autocorrect,
          minLines: minLines,
          maxLines: maxLines,
          textCapitalization: textCapitalization,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            fillColor: scheme.surfaceContainerLowest,
            // The message is drawn below, flush with the label; this only
            // turns the outline red.
            error: error == null ? null : const SizedBox.shrink(),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.small),
            child: Text(
              note,
              style: theme.textTheme.bodySmall?.copyWith(
                color: error != null ? scheme.error : null,
              ),
            ),
          ),
      ],
    );
  }
}
