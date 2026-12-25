import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A one-time code shown as separate boxes, one digit each.
///
/// Underneath is one ordinary text field, so typing moves to the next box
/// by itself, deleting goes back, a pasted message keeps only its digits,
/// and the keyboard can offer the code from Messages or email (iOS
/// one-time-code autofill, Android SMS autofill).
class CodeInput extends StatefulWidget {
  const CodeInput({
    required this.controller,
    required this.focusNode,
    required this.semanticLabel,
    this.length = 6,
    this.hasError = false,
    this.enabled = true,
    this.onChanged,
    this.onCompleted,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Read by screen readers for the field, such as "6-digit code".
  final String semanticLabel;
  final int length;
  final bool hasError;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  /// Called once all boxes are filled.
  final ValueChanged<String>? onCompleted;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    widget.focusNode.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(CodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onChanged);
      widget.focusNode.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    widget.focusNode.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    // The caret always stays after the last digit, so a tap on any box
    // continues where the code left off.
    final value = widget.controller.value;
    final end = value.text.length;
    if (value.selection.baseOffset != end ||
        value.selection.extentOffset != end) {
      widget.controller.selection = TextSelection.collapsed(offset: end);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = widget.controller.text;
    final focused = widget.focusNode.hasFocus;

    final boxes = Row(
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.small),
          Expanded(
            child: _Box(
              digit: i < text.length ? text[i] : '',
              active:
                  focused &&
                  (i == text.length ||
                      (text.length == widget.length && i == widget.length - 1)),
              hasError: widget.hasError,
              style: theme.textTheme.headlineSmall,
              scheme: scheme,
            ),
          ),
        ],
      ],
    );

    return SizedBox(
      height: 56,
      child: Stack(
        children: [
          Positioned.fill(child: ExcludeSemantics(child: boxes)),
          // The real field covers the boxes with invisible text, so taps,
          // long-press paste and autofill all land on it.
          Positioned.fill(
            child: TextSelectionTheme(
              data: const TextSelectionThemeData(
                selectionColor: Colors.transparent,
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                enabled: widget.enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                autocorrect: false,
                enableSuggestions: false,
                showCursor: false,
                maxLength: widget.length,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                style: const TextStyle(color: Colors.transparent, height: 1),
                decoration: InputDecoration(
                  labelText: widget.semanticLabel,
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  // The label is for screen readers only.
                  labelStyle: const TextStyle(color: Colors.transparent),
                  floatingLabelStyle: const TextStyle(
                    color: Colors.transparent,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (value) {
                  widget.onChanged?.call(value);
                  if (value.length == widget.length) {
                    widget.onCompleted?.call(value);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.digit,
    required this.active,
    required this.hasError,
    required this.style,
    required this.scheme,
  });

  final String digit;
  final bool active;
  final bool hasError;
  final TextStyle? style;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final border = hasError
        ? BorderSide(color: scheme.error, width: active ? 2 : 1)
        : active
        ? BorderSide(color: scheme.primary, width: 2)
        : BorderSide(color: scheme.outline);
    return AnimatedContainer(
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.fast,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.fromBorderSide(border),
      ),
      child: Text(digit, style: style),
    );
  }
}
