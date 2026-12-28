import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/widgets/words_entry.dart';

/// One request to meet. A received one leads with what its sender wrote; a
/// sent one with the session that it is for.
class RequestEntry extends StatelessWidget {
  const RequestEntry({
    required this.request,
    required this.now,
    required this.text,
    required this.onOpenProfile,
    required this.onOpenChat,
    required this.onAccept,
    required this.onDecline,
    required this.onCancel,
    required this.onMore,
    super.key,
  });

  final NowInvitation request;
  final DateTime now;
  final DiscoveryText text;
  final VoidCallback onOpenProfile;

  /// Null while there is no chat.
  final VoidCallback? onOpenChat;

  /// The answers are null while one is on its way.
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onCancel;
  final VoidCallback onMore;

  static const _face = 80.0;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final person = request.person;
    final face = Avatar(photo: person.photo?.small, size: _face);
    final chat = PillButton(label: strings.nowOpenChat, onTap: onOpenChat);
    final accepted = request.isAccepted ? strings.nowAccepted : null;
    return switch (request.direction) {
      NowDirection.received => WordsEntry(
        above: accepted,
        isAboveStrong: true,
        headline: request.note.isEmpty
            ? strings.nowWantsToMeet(person.name)
            : request.note,
        name: person.name,
        detail: text.ago(request.sentAt, now: now),
        face: face,
        onTap: onOpenProfile,
        onMore: onMore,
        actions: request.isAccepted
            ? [chat]
            : [
                PillButton(
                  label: strings.nowAccept,
                  semanticLabel: '${strings.nowAccept}, ${person.name}',
                  onTap: onAccept,
                ),
                PillButton(
                  label: strings.nowDecline,
                  semanticLabel: '${strings.nowDecline}, ${person.name}',
                  kind: PillKind.quiet,
                  onTap: onDecline,
                ),
              ],
      ),
      NowDirection.sent => WordsEntry(
        above: accepted ?? strings.nowAsked,
        isAboveStrong: request.isAccepted,
        headline: request.details.headline(strings),
        name: person.name,
        detail: nowForWhat(request.details, text),
        note: request.note.isEmpty ? null : strings.nowYouWrote(request.note),
        face: face,
        onTap: onOpenProfile,
        onMore: onMore,
        actions: [
          if (request.isAccepted) chat,
          PillButton(
            label: request.isAccepted ? strings.nowCantCome : strings.nowCancel,
            kind: PillKind.quiet,
            onTap: onCancel,
          ),
        ],
      ),
    };
  }
}
