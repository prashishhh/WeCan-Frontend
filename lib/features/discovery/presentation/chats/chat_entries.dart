import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/card_rail.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';
import 'package:we_can/features/discovery/presentation/widgets/portrait_tile.dart';

/// What a chat says about itself in the list at one moment.
final class ChatLine {
  ChatLine(
    this.chat, {
    required DateTime now,
    required List<Typist> typists,
    required DiscoveryText text,
  }) : name = chat.name(text.strings),
       typing = typingWords(typists, text.strings),
       words = chat.lastWords(text.strings),
       when = chatWhen(chat.lastActivityAt, text),
       note = _noteOf(chat, now, text),
       _text = text;

  final Conversation chat;
  final String name;

  /// Null while nobody is writing.
  final String? typing;

  /// The last message.
  final String words;
  final String when;

  /// Until when it can be written in, or that it is closed. Null for a chat
  /// that stays open.
  final String? note;
  final DiscoveryText _text;

  static String? _noteOf(Conversation chat, DateTime now, DiscoveryText text) {
    if (!chat.isOpenAt(now)) return text.strings.chatsClosed;
    final closesAt = chat.closesAt;
    // The chat of an activity stays open for days after it. Its page says
    // until when, once that matters.
    return closesAt == null || chat.isGroup
        ? null
        : text.strings.chatsOpenUntil(chatUntil(closesAt, text));
  }

  /// All of it, for screen readers.
  String get label => [
    name,
    if (chat.unread > 0) _text.strings.chatsUnread,
    typing ?? words,
    ?note,
    when,
    if (chat.isMuted) _text.strings.chatsMuted,
  ].join(', ');
}

/// The chats with something new as portraits in a row that scrolls
/// sideways.
class NewChats extends StatelessWidget {
  const NewChats({
    required this.lines,
    required this.onOpen,
    required this.onMore,
    super.key,
  });

  final List<ChatLine> lines;
  final ValueChanged<Conversation> onOpen;
  final ValueChanged<Conversation> onMore;

  /// The row builds all of its portraits at once. More stay in the list.
  static const most = 10;
  static const _wordLines = 2;

  @override
  Widget build(BuildContext context) => CardRail(
    cardWidth: PortraitTile.width,
    children: [
      for (final line in lines)
        PortraitTile(
          key: ValueKey(line.chat.id),
          name: line.name,
          photo: line.chat.person?.photo,
          isGroup: line.chat.isGroup,
          words: _words(context, line),
          label: line.label,
          onTap: () => onOpen(line.chat),
          onLongPress: () => onMore(line.chat),
          longPressLabel: line._text.strings.chatsMenuOf(line.name),
        ),
    ],
  );

  Widget _words(BuildContext context, ChatLine line) {
    final quiet = AppTypography.subheadline.style(
      AppPanelColors.of(context).secondary,
    );
    final note = line.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          line.typing ?? line.words,
          maxLines: _wordLines,
          overflow: TextOverflow.ellipsis,
          style: line.typing == null ? quiet : _live(context, quiet),
        ),
        if (note != null) Text(note, style: quiet),
        if (line.chat.isMuted)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.extraSmall),
            child: _MutedMark(),
          ),
      ],
    );
  }
}

/// One chat in the list of all of them.
class ChatRow extends StatelessWidget {
  const ChatRow({
    required this.line,
    required this.onOpen,
    required this.onMore,
    super.key,
  });

  final ChatLine line;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  static const face = 64.0;

  /// From here on the time stands below the words.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final chat = line.chat;
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final when = Text(
      line.when,
      style: AppTypography.footnote.style(AppPanelColors.of(context).secondary),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
      child: Pressable(
        onTap: onOpen,
        onLongPress: onMore,
        longPressLabel: line._text.strings.chatsMenuOf(line.name),
        label: line.label,
        radius: AppRadius.medium,
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            LetterFace(
              photo: chat.person?.photo?.small,
              name: line.name,
              size: face,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  _line(
                    _name(context, isLarge: isLarge),
                    isLarge ? null : when,
                  ),
                  _line(
                    _words(context),
                    chat.isMuted ? const _MutedMark() : null,
                  ),
                  if (isLarge) when,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _line(Widget words, Widget? end) => Row(
    spacing: AppSpacing.small,
    children: [
      Expanded(child: words),
      ?end,
    ],
  );

  Widget _name(BuildContext context, {required bool isLarge}) => Text(
    line.name,
    maxLines: isLarge ? 2 : 1,
    overflow: TextOverflow.ellipsis,
    style: AppTypography.title3
        .withWeight(FontWeight.w700)
        .style(Theme.of(context).colorScheme.onSurface),
  );

  Widget _words(BuildContext context) {
    final quiet = AppTypography.callout.style(
      AppPanelColors.of(context).secondary,
    );
    return Text(
      line.typing ?? line.note ?? line.words,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: line.typing == null ? quiet : _live(context, quiet),
    );
  }
}

/// For what happens right now.
TextStyle _live(BuildContext context, TextStyle style) => style.copyWith(
  color: Theme.of(context).colorScheme.primary,
  fontWeight: FontWeight.w600,
  fontVariations: const [FontVariation.weight(600)],
);

/// The phone stays silent about this chat.
class _MutedMark extends StatelessWidget {
  const _MutedMark();

  static const _size = 18.0;

  @override
  Widget build(BuildContext context) => AppIcon(
    AppIcons.bellOff,
    size: _size,
    color: AppPanelColors.of(context).secondary,
  );
}
