import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';

/// The optional note of a session. It counts characters once there are
/// some, and says under the field what has to be corrected.
class NoteField extends StatelessWidget {
  const NoteField({
    required this.controller,
    required this.enabled,
    required this.error,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? error;
  final VoidCallback onChanged;

  static const _limit = NowChoices.longestNote;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final used = controller.text.characters.length;
    final error = this.error;
    final small = AppTypography.footnote.style(colors.onFeatureSecondary);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      borderSide: BorderSide.none,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.extraSmall,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          keyboardAppearance: Brightness.dark,
          cursorColor: colors.onFeature,
          inputFormatters: [LengthLimitingTextInputFormatter(_limit)],
          onChanged: (_) => onChanged(),
          style: AppTypography.callout.style(colors.onFeature),
          decoration: InputDecoration(
            hintText: strings.nowNoteHint,
            hintStyle: AppTypography.callout.style(colors.onFeatureSecondary),
            fillColor: colors.featureTrack,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.mediumLarge,
              vertical: AppSpacing.medium,
            ),
            border: border,
            enabledBorder: border,
            disabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: colors.onFeature, width: 2),
            ),
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppTypography.footnote
                  .withWeight(FontWeight.w600)
                  .style(colors.onFeature),
            ),
          ),
        if (used > 0)
          Text(
            strings.applyCount(used, _limit),
            semanticsLabel: strings.applyCountLabel(_limit - used),
            textAlign: TextAlign.end,
            style: small,
          ),
      ],
    );
  }
}
