import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/people/people_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';
import 'package:we_can/features/discovery/presentation/widgets/words_entry.dart';

/// Somebody in the list of people: what both like as the headline, then
/// who it is, and the next step between the two.
class PersonEntry extends StatelessWidget {
  const PersonEntry({
    required this.person,
    required this.onOpen,
    required this.onConnect,
    required this.onChat,
    required this.onMore,
    super.key,
  });

  final Person person;
  final VoidCallback onOpen;
  final VoidCallback onConnect;
  final VoidCallback onChat;
  final VoidCallback? onMore;

  /// The size of the round photo.
  static const face = 112.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = person.displayName;
    return WordsEntry(
      headline: person.headline(strings),
      name: person.nameAndAge(strings),
      detail: person.place(strings),
      face: LetterFace(photo: person.photo?.small, name: name, size: face),
      isMoreBeside: true,
      moreLabel: strings.meetMore(name),
      onTap: onOpen,
      onMore: onMore,
      actions: [
        switch (person.contact) {
          ContactState.none => PillButton(
            label: strings.offerConnect,
            semanticLabel: strings.meetConnectWith(name),
            onTap: onConnect,
          ),
          ContactState.requestSent => const _Asked(),
          // The page of the person has what they wrote.
          ContactState.requestReceived => PillButton(
            label: strings.meetAnswer,
            semanticLabel: strings.meetAnswerName(name),
            onTap: onOpen,
          ),
          ContactState.connected => PillButton(
            label: strings.nowOpenChat,
            semanticLabel: strings.meetChatWith(name),
            kind: PillKind.quiet,
            onTap: onChat,
          ),
        },
      ],
    );
  }
}

class _Asked extends StatelessWidget {
  const _Asked();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
    child: Align(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        AppLocalizations.of(context).offerRequestSent,
        style: AppTypography.subheadline
            .withWeight(FontWeight.w600)
            .style(AppPanelColors.of(context).secondary),
      ),
    ),
  );
}
