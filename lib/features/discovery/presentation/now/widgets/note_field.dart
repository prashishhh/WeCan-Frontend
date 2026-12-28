import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';

/// The optional words of a session or a request, on the midnight page. It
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
    this.isHeadline = false,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? error;
  final VoidCallback onChanged;
  final String hint;

  /// Said under the field from the start.
  final String? help;

  /// Writes as large as others will read it, without a box around it.
  final bool isHeadline;

  static const _limit = NowChoices.longestNote;
  static const _maxHeadlineScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final used = controller.text.characters.length;
    final help = this.help;
    final small = AppTypography.footnote.style(colors.onFeatureSecondary);
    final field = isHeadline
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
                  strings.nowNoteCount(used, _limit),
                  semanticsLabel: strings.applyCountLabel(_limit - used),
                  style: small,
                ),
            ],
          ),
      ],
    );
  }

  Widget _field(BuildContext context, AppPanelColors colors) {
    final type = isHeadline ? AppTypography.display : AppTypography.callout;
    final border = isHeadline
        ? InputBorder.none
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.extraLarge),
            borderSide: BorderSide.none,
          );
    return TextField(
      controller: controller,
      enabled: enabled,
      minLines: 1,
      maxLines: isHeadline ? 6 : 3,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      keyboardAppearance: Brightness.dark,
      cursorColor: colors.onFeature,
      inputFormatters: [LengthLimitingTextInputFormatter(_limit)],
      onChanged: (_) => onChanged(),
      style: type.style(colors.onFeature),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 3,
        hintStyle: type.style(
          isHeadline
              ? colors.onFeature.withValues(alpha: 0.6)
              : colors.onFeatureSecondary,
        ),
        filled: !isHeadline,
        fillColor: colors.featureTrack,
        isCollapsed: isHeadline,
        contentPadding: isHeadline
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.mediumLarge,
                vertical: AppSpacing.medium,
              ),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: isHeadline
            ? border
            : border.copyWith(
                borderSide: BorderSide(color: colors.onFeature, width: 2),
              ),
      ),
    );
  }
}
