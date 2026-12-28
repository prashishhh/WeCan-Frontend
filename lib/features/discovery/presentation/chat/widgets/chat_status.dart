import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// Says until when a chat takes messages, or that it is closed, with the
/// step that keeps it open. A chat without an end shows nothing.
class ChatStatus extends StatelessWidget {
  const ChatStatus({
    required this.conversation,
    required this.isOpen,
    required this.contact,
    required this.text,
    required this.isStacked,
    required this.onConnect,
    required this.onAnswer,
    super.key,
  });

  final Conversation conversation;
  final bool isOpen;
  final ContactState contact;
  final DiscoveryText text;

  /// Among the messages, with the button under the words, where the screen
  /// is low or the text large. Otherwise it has a line of its own.
  final bool isStacked;

  /// Null while it cannot be pressed.
  final VoidCallback? onConnect;
  final VoidCallback? onAnswer;

  /// Whether there is anything to say about [conversation].
  static bool isNeeded(Conversation conversation, {required bool isOpen}) =>
      !isOpen || conversation.closesAt != null;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final (words, action) = _content(colors);
    final sentence = Text(
      words,
      style: AppTypography.subheadline.style(colors.secondary),
    );
    if (isStacked) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.small,
          children: [sentence, ?action],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenEdge,
        vertical: AppSpacing.small,
      ),
      child: Row(
        spacing: AppSpacing.smallMedium,
        children: [
          Expanded(child: sentence),
          ?action,
        ],
      ),
    );
  }

  (String, Widget?) _content(AppPanelColors colors) {
    final strings = text.strings;
    final person = conversation.person;
    final closesAt = conversation.closesAt;
    // Nobody is left to connect with, or being connected does not help.
    if (person == null || contact == ContactState.connected) {
      return (strings.chatClosed, null);
    }
    final until = isOpen && closesAt != null ? _until(closesAt) : null;
    return switch (contact) {
      ContactState.requestReceived => (
        until == null
            ? strings.chatClosedAsks(person.name)
            : strings.chatAsksToConnect(person.name),
        PillButton(label: strings.nowConnectAnswer, onTap: onAnswer),
      ),
      ContactState.requestSent => (
        until == null
            ? strings.chatClosedRequested
            : strings.chatOpenUntilRequested(until),
        Text(
          strings.nowConnectSent,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(colors.secondary),
        ),
      ),
      ContactState.none || ContactState.connected => (
        until == null
            ? strings.chatClosedConnect
            : strings.chatOpenUntil(until),
        PillButton(
          label: strings.offerConnect,
          kind: until == null ? PillKind.primary : PillKind.quiet,
          onTap: onConnect,
        ),
      ),
    };
  }

  /// "tomorrow, 5:15 PM", within a sentence.
  String _until(DateTime moment) => text.strings.chatUntil(
    switch (NepalTime.dayOf(moment).difference(text.today).inDays) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'other',
    },
    text.date(moment),
    text.time(moment),
  );
}
