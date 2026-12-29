import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';

/// How a [NoteField] looks.
enum NoteLook {
  /// In a filled box.
  boxed,

  /// As large as others will read it, without a box around it.
  headline,

  /// Like [headline], for longer words.
  words,
}

/// Something to write on a midnight page. It
/// counts characters once there are some, and says under the field what has
/// to be corrected.
class NoteField extends StatelessWidget {
  const NoteField({
    required this.controller,
    required this.enabled,
    required this.error,
    required this.onChanged,
    required this.hint,
    this.help,
    this.look = NoteLook.boxed,
    this.limit = NowChoices.longestNote,
    this.keyboardType,
    this.isOneLine = false,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? error;
  final VoidCallback onChanged;
  final String hint;

  /// Said under the field from the start.
  final String? help;

  final NoteLook look;

  /// The most characters.
  final int limit;
  final TextInputType? keyboardType;

  /// Takes no line breaks, for a title. Long ones still wrap.
  final bool isOneLine;

  static const _maxHeadlineScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final used = controller.text.characters.length;
    final help = this.help;
    final small = AppTypography.footnote.style(colors.onFeatureSecondary);
    final field = look == NoteLook.headline
        ? MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxHeadlineScale,
            child: _field(context, colors),
          )
        : _field(context, colors);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.extraSmall,
      children: [
        field,
        if (error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppTypography.footnote
                  .withWeight(FontWeight.w600)
                  .style(colors.onFeature),
            ),
          ),
        if (help != null || used > 0)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.medium,
            children: [
              Expanded(child: Text(help ?? '', style: small)),
              if (used > 0)
                Text(
                  strings.nowNoteCount(used, limit),
                  semanticsLabel: strings.applyCountLabel(limit - used),
                  style: small,
                ),
            ],
          ),
      ],
    );
  }

  Widget _field(BuildContext context, AppPanelColors colors) {
    final isBoxed = look == NoteLook.boxed;
    final type = switch (look) {
      NoteLook.boxed => AppTypography.callout,
      NoteLook.headline => AppTypography.display,
      NoteLook.words => AppTypography.title3,
    };
    final border = !isBoxed
        ? InputBorder.none
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.extraLarge),
            borderSide: BorderSide.none,
          );
    return TextField(
      controller: controller,
      enabled: enabled,
      minLines: 1,
      maxLines: isBoxed ? 3 : 8,
      textCapitalization: TextCapitalization.sentences,
      keyboardType: keyboardType,
      textInputAction: look == NoteLook.words
          ? TextInputAction.newline
          : TextInputAction.done,
      keyboardAppearance: Brightness.dark,
      cursorColor: colors.onFeature,
      inputFormatters: [
        LengthLimitingTextInputFormatter(limit),
        if (isOneLine) FilteringTextInputFormatter.singleLineFormatter,
      ],
      onChanged: (_) => onChanged(),
      style: type.style(colors.onFeature),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 3,
        maintainHintSize: false,
        hintStyle: type.style(
          !isBoxed
              ? colors.onFeature.withValues(alpha: 0.6)
              : colors.onFeatureSecondary,
        ),
        filled: isBoxed,
        fillColor: colors.featureTrack,
        isCollapsed: !isBoxed,
        contentPadding: switch (look) {
          NoteLook.boxed => const EdgeInsets.symmetric(
            horizontal: AppSpacing.mediumLarge,
            vertical: AppSpacing.medium,
          ),
          NoteLook.headline => const EdgeInsets.symmetric(
            vertical: AppSpacing.extraSmall,
          ),
          // Makes a single line easy to tap.
          NoteLook.words => const EdgeInsets.symmetric(
            vertical: AppSpacing.smallMedium,
          ),
        },
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: !isBoxed
            ? border
            : border.copyWith(
                borderSide: BorderSide(color: colors.onFeature, width: 2),
              ),
      ),
    );
  }
}
