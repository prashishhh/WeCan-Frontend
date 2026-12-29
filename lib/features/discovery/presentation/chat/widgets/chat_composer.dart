import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';

/// The field for a new message, or for a reply in a community. The button
/// appears once there is something to send, and a count once the longest
/// text is near.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.controller,
    required this.onSend,
    required this.maxLines,
    this.onTyping,
    this.longest = ChatMessage.longestText,
    this.hint,
    this.sendLabel,
    super.key,
  });

  final TextEditingController controller;

  /// Called with the text, without spaces around it.
  final ValueChanged<String> onSend;

  /// Called with every change that leaves something to send.
  final VoidCallback? onTyping;

  /// How tall the field may grow before it scrolls.
  final int maxLines;

  /// The most characters the backend takes.
  final int longest;

  /// Null for the words of a chat.
  final String? hint;
  final String? sendLabel;

  /// How much room is left when the count appears.
  static const _countLast = 200;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenEdge,
      vertical: AppSpacing.extraSmall,
    ),
    child: ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, field) {
        final strings = AppLocalizations.of(context);
        final text = value.text.trim();
        // The backend counts UTF-16 code units, as Dart does.
        final left = longest - text.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.extraSmall,
          children: [
            if (left <= _countLast)
              Text(
                strings.nowNoteCount(text.length, longest),
                semanticsLabel: left < 0 ? null : strings.applyCountLabel(left),
                style: AppTypography.footnote.style(
                  left < 0
                      ? Theme.of(context).colorScheme.error
                      : AppPanelColors.of(context).secondary,
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpacing.small,
              children: [
                Expanded(child: field!),
                if (text.isNotEmpty)
                  PillButton(
                    label: sendLabel ?? strings.chatSend,
                    onTap: left < 0 ? null : () => onSend(text),
                  ),
              ],
            ),
          ],
        );
      },
      child: _field(context),
    ),
  );

  Widget _field(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      onChanged: (text) {
        if (text.trim().isNotEmpty) onTyping?.call();
      },
      minLines: 1,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      keyboardType: TextInputType.multiline,
      style: AppTypography.body.style(Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: hint ?? AppLocalizations.of(context).chatHint,
        hintStyle: AppTypography.body.style(colors.secondary),
        filled: true,
        fillColor: colors.card,
        isDense: true,
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.smallMedium,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}
