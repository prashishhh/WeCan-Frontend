import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// One message: the person's own at the end of the line on navy, everybody
/// else's at its start on the quiet card colour. The words are plain text,
/// so an address in them cannot be tapped.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    required this.text,
    required this.isMine,
    required this.label,
    this.sender,
    this.face,
    this.isSending = false,
    this.problem,
    this.isNews = false,
    this.onTap,
    this.onHold,
    this.holdLabel,
    super.key,
  });

  /// Null for a message that was deleted.
  final String? text;
  final bool isMine;

  /// Read aloud instead of [text]: who wrote it, and when.
  final String label;

  /// Shown above the words in a group.
  final String? sender;

  /// Beside the words in a group.
  final Widget? face;

  /// Whether the server has not taken it yet.
  final bool isSending;

  /// Shown under a message that was not sent.
  final String? problem;

  /// Whether screen readers say it as soon as it appears.
  final bool isNews;

  /// Null when a tap does nothing.
  final VoidCallback? onTap;

  /// Called by pressing and holding. Null when there is nothing to do about
  /// it.
  final VoidCallback? onHold;

  /// Names [onHold] for screen readers.
  final String? holdLabel;

  static const faceSize = 40.0;
  static const _besideFace =
      faceSize + AppSpacing.small + AppSpacing.extraSmall;
  static const _widthShare = 0.78;
  static const _widest = 420.0;
  static const _sendingOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = this.text;
    final sender = this.sender;
    final face = this.face;
    final holdLabel = this.holdLabel;
    final word = isMine ? colors.onFeature : scheme.onSurface;
    final problem = this.problem;
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: min(MediaQuery.sizeOf(context).width * _widthShare, _widest),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.smallMedium,
      ),
      decoration: BoxDecoration(
        // Only an outline is left of a deleted message.
        color: text == null
            ? null
            : isMine
            ? colors.feature
            : colors.card,
        border: text == null ? Border.all(color: colors.card, width: 2) : null,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Text(
        text ?? strings.chatDeletedMessage,
        style: AppTypography.callout.style(
          text == null ? colors.secondary : word,
        ),
      ),
    );
    return Align(
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Semantics(
        container: true,
        liveRegion: isNews,
        button: onTap != null,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        customSemanticsActions: {
          if (holdLabel != null)
            CustomSemanticsAction(label: holdLabel): ?onHold,
        },
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onHold,
          child: Column(
            crossAxisAlignment: isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              if (sender != null)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: face == null ? 0 : _besideFace,
                  ),
                  child: Text(
                    sender,
                    style: AppTypography.footnote
                        .withWeight(FontWeight.w600)
                        .style(scheme.onSurface),
                  ),
                ),
              if (face == null)
                Opacity(opacity: isSending ? _sendingOpacity : 1, child: bubble)
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpacing.small,
                  children: [
                    SizedBox.square(dimension: faceSize, child: face),
                    Flexible(child: bubble),
                  ],
                ),
              if (problem != null)
                Text(
                  problem,
                  style: AppTypography.footnote.style(scheme.error),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
