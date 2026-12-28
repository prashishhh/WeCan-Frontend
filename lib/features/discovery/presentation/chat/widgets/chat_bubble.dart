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
    this.isSending = false,
    this.problem,
    this.isNews = false,
    this.onTap,
    this.onReport,
    super.key,
  });

  /// Null for a message whose sender deleted their account.
  final String? text;
  final bool isMine;

  /// Read aloud instead of [text]: who wrote it, and when.
  final String label;

  /// Shown above the words in a group.
  final String? sender;

  /// Whether the server has not taken it yet.
  final bool isSending;

  /// Shown under a message that was not sent.
  final String? problem;

  /// Whether screen readers say it as soon as it appears.
  final bool isNews;

  /// Null when a tap does nothing.
  final VoidCallback? onTap;

  /// Opened by pressing and holding. Null when there is nothing to report.
  final VoidCallback? onReport;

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
    final onReport = this.onReport;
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
        color: isMine ? colors.feature : colors.card,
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
          CustomSemanticsAction(label: strings.chatReportMessage): ?onReport,
        },
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onReport,
          child: Column(
            crossAxisAlignment: isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              if (sender != null)
                Text(
                  sender,
                  style: AppTypography.footnote.style(colors.secondary),
                ),
              Opacity(opacity: isSending ? _sendingOpacity : 1, child: bubble),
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
