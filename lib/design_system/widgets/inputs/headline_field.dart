import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// Something to write on a plain page, as large as others will read it and
/// without a box around it.
class HeadlineField extends StatelessWidget {
  const HeadlineField({
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.longest,
    this.enabled = true,
    this.autofocus = false,
    this.prefix,
    this.isName = false,
    this.hint,
    this.type = AppTypography.title1,
    this.capitalization = TextCapitalization.sentences,
    this.inputFormatters = const [],
    this.keyboardType,
    this.autofillHints = const [],
    super.key,
  });

  final TextEditingController controller;

  /// Read by screen readers.
  final String label;
  final VoidCallback onChanged;

  /// The most visible characters.
  final int longest;
  final bool enabled;
  final bool autofocus;

  /// Stands before the words and cannot be changed, such as "@".
  final String? prefix;

  /// One line in the dial size, which gets smaller to show all of a long
  /// name. Otherwise it is a text of a few lines.
  final bool isName;

  /// Stands here until something is written.
  final String? hint;

  /// The size of a text. A name has its own sizes.
  final AppTextStyle type;
  final TextCapitalization capitalization;
  final List<TextInputFormatter> inputFormatters;
  final TextInputType? keyboardType;
  final Iterable<String> autofillHints;

  static const _nameSizes = [
    AppTypography.dial,
    AppTypography.poster,
    AppTypography.title1,
    AppTypography.title2,
  ];
  static const _maxScale = 1.3;

  /// Room for the caret behind the last letter.
  static const _caret = 6.0;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _maxScale,
    child: !isName
        ? _field(context, type.withWeight(FontWeight.w700))
        : LayoutBuilder(
            builder: (context, box) => ListenableBuilder(
              listenable: controller,
              builder: (context, _) =>
                  _field(context, _fitting(context, box.maxWidth)),
            ),
          ),
  );

  AppTextStyle _fitting(BuildContext context, double width) =>
      _nameSizes.firstWhere((type) {
        final painter = TextPainter(
          text: TextSpan(
            text: '${prefix ?? ''}${controller.text}',
            style: type.style(Colors.transparent),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fits = painter.width + _caret <= width;
        painter.dispose();
        return fits;
      }, orElse: () => _nameSizes.last);

  Widget _field(BuildContext context, AppTextStyle type) {
    final scheme = Theme.of(context).colorScheme;
    final prefix = this.prefix;
    final line = MediaQuery.textScalerOf(context).scale(type.lineHeight);
    // Keeps a small name easy to tap.
    final room = math.max(0, AppSpacing.minTapTarget - line) / 2;
    final field = Semantics(
      label: label,
      child: TextField(
        controller: controller,
        enabled: enabled,
        autofocus: autofocus,
        minLines: 1,
        maxLines: isName ? 1 : null,
        textCapitalization: capitalization,
        autocorrect: !isName,
        enableSuggestions: !isName,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        textInputAction: isName
            ? TextInputAction.done
            : TextInputAction.newline,
        cursorColor: scheme.primary,
        inputFormatters: [
          LengthLimitingTextInputFormatter(longest),
          ...inputFormatters,
        ],
        onChanged: (_) => onChanged(),
        style: type.style(scheme.onSurface),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 3,
          hintStyle: type.style(AppPanelColors.of(context).secondary),
          filled: false,
          isCollapsed: true,
          contentPadding: EdgeInsets.symmetric(vertical: room),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
    if (prefix == null) return field;
    return Row(
      children: [
        ExcludeSemantics(
          child: Text(
            prefix,
            style: type.style(AppPanelColors.of(context).secondary),
          ),
        ),
        Expanded(child: field),
      ],
    );
  }
}
