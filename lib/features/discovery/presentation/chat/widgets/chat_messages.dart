import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_controller.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_bubble.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_group_parts.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_typing_row.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// The messages of a chat, the newest at the bottom. Older ones load while
/// the person scrolls up, without moving what they read.
class ChatMessages extends StatelessWidget {
  const ChatMessages({
    required this.data,
    required this.isOpen,
    required this.text,
    required this.onLoadOlder,
    required this.onHold,
    required this.onNotSent,
    this.typists = const [],
    this.members,
    this.footer,
    super.key,
  });

  final ChatData data;

  /// Whether a message that failed can still be sent.
  final bool isOpen;
  final DiscoveryText text;
  final void Function({bool again}) onLoadOlder;

  /// Called when a message that still has its words is held.
  final ValueChanged<ChatMessage> onHold;

  /// Who is writing right now.
  final List<Typist> typists;

  /// Everybody else in a group, for their faces. Null while they load.
  final List<PlanPerson>? members;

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
    final isGroup = data.conversation.isGroup;
    final typing = typingWords(typists, text.strings);
    final isEmpty = messages.isEmpty && outgoing.isEmpty;
    final photos = {
      for (final one in members ?? const <PlanPerson>[])
        one.userId: one.photo?.small,
    };
    // From the bottom up, because the list is drawn from there.
    final rows = <Widget Function(BuildContext)>[
      if (footer != null) (_) => footer,
      if (typing != null)
        (_) => ChatTypingRow(
          words: typing,
          faces: [
            if (isGroup)
              for (final one in typists)
                (name: one.name, photo: photos[one.userId]),
          ],
        ),
      for (final (index, one) in outgoing.indexed.toList().reversed)
        (_) => index == 0 && !(messages.lastOrNull?.isMine ?? true)
            ? _apart(_outgoing(one))
            : _outgoing(one),
      for (final index in Iterable<int>.generate(
        messages.length,
      ).toList().reversed)
        (context) => _message(context, index, photos),
      if (isEmpty)
        (context) => isGroup
            ? ChatGroupStart(members: members)
            : _line(context, text.strings.chatEmpty),
      _start,
    ];
    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.extentAfter < _loadAhead) onLoadOlder();
        return false;
      },
      child: Align(
        alignment: isEmpty && isGroup ? Alignment.center : Alignment.topCenter,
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
            padding: const EdgeInsets.only(bottom: AppSpacing.extraSmall),
            child: rows[index](context),
          ),
        ),
      ),
    );
  }

  Widget _message(
    BuildContext context,
    int index,
    Map<String, String?> photos,
  ) {
    final message = data.messages[index];
    final before = index == 0 ? null : data.messages[index - 1];
    final after = index + 1 < data.messages.length
        ? data.messages[index + 1]
        : null;
    final sender = _sender(message);
    final isNewTime = _startsAnew(before, message);
    final isFirst = isNewTime || !_isSameSender(before, message);
    final isLast =
        after == null ||
        _startsAnew(message, after) ||
        !_isSameSender(message, after);
    final showsWho = data.conversation.isGroup && !message.isMine;
    final bubble = ChatBubble(
      key: ValueKey(message.id),
      text: message.text,
      isMine: message.isMine,
      sender: showsWho && isFirst ? sender : null,
      face: !showsWho
          ? null
          : isLast
          ? LetterFace(
              photo: photos[message.senderId],
              name: sender,
              size: ChatBubble.faceSize,
            )
          : const SizedBox.shrink(),
      isNews: index == data.messages.length - 1 && !message.isMine,
      label: text.strings.chatBubbleLabel(
        sender,
        text.time(message.sentAt),
        message.text ?? text.strings.chatDeletedMessage,
      ),
      onHold: message.isDeleted ? null : () => onHold(message),
      holdLabel: message.isMine || data.conversation.isGroup
          ? text.strings.chatMessageMenu
          : text.strings.chatReportMessage,
    );
    if (isNewTime) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_line(context, _when(message.sentAt)), bubble],
      );
    }
    return isFirst ? _apart(bubble) : bubble;
  }

  /// Messages of one person stand close together, others further apart.
  static Widget _apart(Widget bubble) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.smallMedium),
    child: bubble,
  );

  static bool _isSameSender(ChatMessage? one, ChatMessage other) =>
      one != null &&
      one.isMine == other.isMine &&
      one.senderId == other.senderId &&
      one.senderName == other.senderName;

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
