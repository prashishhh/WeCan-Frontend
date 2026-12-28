import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';

/// The top of a chat: the way back, whom it is with, and how they met.
class ChatHeader extends StatelessWidget {
  const ChatHeader({
    required this.conversation,
    required this.onBack,
    required this.onOpenProfile,
    required this.onMore,
    super.key,
  });

  /// Null while the chat loads.
  final Conversation? conversation;
  final VoidCallback onBack;

  /// Called with the id of the other person.
  final ValueChanged<String> onOpenProfile;
  final VoidCallback onMore;

  static const _face = 44.0;
  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final conversation = this.conversation;
    final person = conversation?.person;
    final who = conversation == null
        ? const SizedBox.shrink()
        : _who(context, conversation, strings);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.extraSmall,
        AppSpacing.medium,
        AppSpacing.small,
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: Row(
          spacing: AppSpacing.small,
          children: [
            RoundIconButton(
              icon: AppIcons.back,
              label: strings.backLabel,
              onTap: onBack,
            ),
            Expanded(
              child: person == null
                  ? who
                  : Pressable(
                      onTap: () => onOpenProfile(person.userId),
                      label: strings.chatOpenProfile(person.name),
                      radius: AppRadius.medium,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTapTarget,
                        ),
                        child: who,
                      ),
                    ),
            ),
            if (person != null)
              RoundIconButton(
                icon: AppIcons.more,
                label: strings.chatMore(person.name),
                onTap: onMore,
              ),
          ],
        ),
      ),
    );
  }

  Widget _who(
    BuildContext context,
    Conversation conversation,
    AppLocalizations strings,
  ) {
    final person = conversation.person;
    final name = conversation.isGroup
        ? conversation.groupTitle ?? strings.chatGroup
        : person?.name ?? strings.chatDeletedPerson;
    final reasons = conversation.reasons;
    // How they met says more than that they are connected by now.
    final reason = person == null || reasons.isEmpty
        ? null
        : reasons.firstWhere(
            (one) => one != ChatReason.connection,
            orElse: () => ChatReason.connection,
          );
    return Row(
      spacing: AppSpacing.smallMedium,
      children: [
        if (!conversation.isGroup)
          Avatar(photo: person?.photo?.small, size: _face),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headline.style(
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              if (reason != null)
                Text(
                  strings.chatReason(reason.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnote.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
