import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_controller.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_bubble.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// The messages of a chat, the newest at the bottom. Older ones load while
/// the person scrolls up, without moving what they read.
class ChatMessages extends StatelessWidget {
  const ChatMessages({
    required this.data,
    required this.isOpen,
    required this.text,
    required this.onLoadOlder,
    required this.onReport,
    required this.onNotSent,
    this.footer,
    super.key,
  });

  final ChatData data;

  /// Whether a message that failed can still be sent.
  final bool isOpen;
  final DiscoveryText text;
  final void Function({bool again}) onLoadOlder;
  final ValueChanged<ChatMessage> onReport;

  /// Called when a message that was not sent is tapped.
  final ValueChanged<OutgoingMessage> onNotSent;

  /// Scrolls along under the newest message, where the screen has no room
  /// to keep it in place.
  final Widget? footer;

  /// How far from the oldest message the ones before it start to load.
  static const _loadAhead = 600.0;

  /// A pause this long gets a new line with the time.
  static const _pause = Duration(hours: 1);

  /// A short chat begins at the top of the page, a long one ends at its
  /// bottom.
  static const _short = 20;

  @override
  Widget build(BuildContext context) {
    final messages = data.messages;
    final outgoing = data.outgoing;
    final footer = this.footer;
    // From the bottom up, because the list is drawn from there.
    final rows = <Widget Function(BuildContext)>[
      if (footer != null) (_) => footer,
      for (final one in outgoing.reversed) (_) => _outgoing(one),
      for (final index in Iterable<int>.generate(
        messages.length,
      ).toList().reversed)
        (context) => _message(context, index),
      if (messages.isEmpty && outgoing.isEmpty)
        (context) => _line(context, text.strings.chatEmpty),
      _start,
    ];
    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.extentAfter < _loadAhead) onLoadOlder();
        return false;
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ListView.builder(
          reverse: true,
          shrinkWrap: rows.length < _short && !data.hasOlder,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenEdge,
            vertical: AppSpacing.small,
          ),
          itemCount: rows.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: rows[index](context),
          ),
        ),
      ),
    );
  }

  Widget _message(BuildContext context, int index) {
    final message = data.messages[index];
    final before = index == 0 ? null : data.messages[index - 1];
    final sender = _sender(message);
    final bubble = ChatBubble(
      key: ValueKey(message.id),
      text: message.text,
      isMine: message.isMine,
      sender:
          data.conversation.isGroup &&
              !message.isMine &&
              before?.senderName != message.senderName
          ? sender
          : null,
      isNews: index == data.messages.length - 1 && !message.isMine,
      label: text.strings.chatBubbleLabel(
        sender,
        text.time(message.sentAt),
        message.text ?? text.strings.chatDeletedMessage,
      ),
      onReport: message.isMine || message.text == null
          ? null
          : () => onReport(message),
    );
    if (!_startsAnew(before, message)) return bubble;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_line(context, _when(message.sentAt)), bubble],
    );
  }

  String _sender(ChatMessage message) {
    final strings = text.strings;
    if (message.isMine) return strings.chatYou;
    return message.senderName ??
        data.conversation.person?.name ??
        strings.chatDeletedPerson;
  }

  static bool _startsAnew(ChatMessage? before, ChatMessage message) =>
      before == null ||
      message.sentAt.difference(before.sentAt) >= _pause ||
      NepalTime.dayOf(before.sentAt) != NepalTime.dayOf(message.sentAt);

  /// "Today, 4:00 PM" or "Yesterday, 4:00 PM".
  String _when(DateTime moment) {
    final days = NepalTime.dayOf(moment).difference(text.today).inDays;
    return days == -1
        ? text.strings.dayAndTime(text.strings.dayYesterday, text.time(moment))
        : text.dayAndTime(moment);
  }

  Widget _outgoing(OutgoingMessage message) {
    final strings = text.strings;
    final problem = !message.hasFailed
        ? null
        : isOpen
        ? strings.chatNotSent
        : strings.chatNotSentClosed;
    return ChatBubble(
      key: ValueKey(message.clientMessageId),
      text: message.text,
      isMine: true,
      isSending: !message.hasFailed,
      problem: problem,
      label: strings.chatBubbleLabel(
        strings.chatYou,
        problem ?? strings.chatSending,
        message.text,
      ),
      isNews: message.hasFailed,
      onTap: message.hasFailed ? () => onNotSent(message) : null,
    );
  }

  /// What stands above the first message.
  Widget _start(BuildContext context) {
    if (data.olderFailed) {
      return Pressable(
        onTap: () => onLoadOlder(again: true),
        radius: AppRadius.medium,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Center(child: _line(context, text.strings.chatOlderFailed)),
        ),
      );
    }
    if (data.hasOlder) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: SizedBox.square(
            dimension: AppSpacing.large,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: text.strings.homeLoading,
            ),
          ),
        ),
      );
    }
    return data.conversation.reasons.contains(ChatReason.nowInvitation)
        ? _line(context, text.strings.chatTip)
        : const SizedBox.shrink();
  }

  Widget _line(BuildContext context, String words) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
    child: Text(
      words,
      textAlign: TextAlign.center,
      style: AppTypography.footnote.style(AppPanelColors.of(context).secondary),
    ),
  );
}
