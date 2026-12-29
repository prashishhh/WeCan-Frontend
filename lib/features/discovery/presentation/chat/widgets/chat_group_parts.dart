import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// The page of a group before anybody wrote: who else is in, and an
/// invitation to begin.
class ChatGroupStart extends StatelessWidget {
  const ChatGroupStart({required this.members, super.key});

  /// Everybody else. Null while they load.
  final List<PlanPerson>? members;

  static const _face = 84.0;
  static const _faces = 3;
  static const _maxTitleScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final members = this.members;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.extraLarge),
      child: Column(
        spacing: AppSpacing.small,
        children: [
          if (members != null && members.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.medium),
              child: Wrap(
                spacing: AppSpacing.smallMedium,
                runSpacing: AppSpacing.smallMedium,
                alignment: WrapAlignment.center,
                children: [
                  for (final person in members.take(_faces))
                    LetterFace(
                      photo: person.photo?.small,
                      name: person.name,
                      size: _face,
                    ),
                ],
              ),
            ),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxTitleScale,
            child: Text(
              strings.chatsSayHello,
              textAlign: TextAlign.center,
              style: AppTypography.display.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          if (members != null)
            Text(
              _whoIsIn([for (final one in members) one.name], strings),
              textAlign: TextAlign.center,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
        ],
      ),
    );
  }

  static String _whoIsIn(List<String> names, AppLocalizations strings) =>
      switch (names) {
        [] => strings.chatOnlyYou,
        [final one] => strings.chatOthersIn(one, 1),
        [final one, final two] => strings.chatOthersIn(
          strings.chatTwoNames(one, two),
          2,
        ),
        [final one, final two, final three] => strings.chatOthersIn(
          strings.chatThreeNames(one, two, three),
          3,
        ),
        [final one, final two, ...final others] => strings.chatOthersMany(
          '$one, $two',
          others.length,
        ),
      };
}

/// What stands under the messages of a group once the activity is over:
/// until when it takes messages, and after that the way out.
class ChatGroupStatus extends StatelessWidget {
  const ChatGroupStatus({
    required this.conversation,
    required this.isOpen,
    required this.text,
    required this.onLeave,
    super.key,
  });

  final Conversation conversation;
  final bool isOpen;
  final DiscoveryText text;

  /// Null while it cannot be pressed.
  final VoidCallback? onLeave;

  /// The backend closes the chat this long after the activity ended or was
  /// cancelled. Before that the end is not worth a line.
  static const _openAfter = Duration(days: 7);

  static bool isNeeded(
    Conversation conversation, {
    required bool isOpen,
    required DateTime now,
  }) {
    final closesAt = conversation.closesAt;
    return !isOpen ||
        (closesAt != null && closesAt.difference(now) <= _openAfter);
  }

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final closesAt = conversation.closesAt;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenEdge,
        vertical: AppSpacing.small,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.smallMedium,
        children: [
          Text(
            isOpen && closesAt != null
                ? strings.chatOpenUntilGroup(chatUntil(closesAt, text))
                : strings.chatClosed,
            textAlign: TextAlign.center,
            style: AppTypography.subheadline.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
          if (!isOpen)
            WeCanButton(
              label: strings.chatLeave,
              kind: WeCanButtonKind.tonal,
              onPressed: onLeave,
            ),
        ],
      ),
    );
  }
}
