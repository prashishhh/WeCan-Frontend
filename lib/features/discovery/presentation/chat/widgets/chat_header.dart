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
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';

/// The top of a chat: the way back, whom it is with, and how they met or
/// when the activity is.
class ChatHeader extends StatelessWidget {
  const ChatHeader({
    required this.conversation,
    required this.onBack,
    required this.onOpenProfile,
    required this.onMore,
    this.groupTime,
    super.key,
  });

  /// Null while the chat loads.
  final Conversation? conversation;

  /// When the activity of a group is or was. Null while that is not known.
  final String? groupTime;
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
            if (conversation != null)
              RoundIconButton(
                icon: AppIcons.more,
                label: strings.chatOptions,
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
    final isGroup = conversation.isGroup;
    final reasons = conversation.reasons;
    // How they met says more than that they are connected by now.
    final reason = person == null || reasons.isEmpty
        ? null
        : reasons.firstWhere(
            (one) => one != ChatReason.connection,
            orElse: () => ChatReason.connection,
          );
    final below = isGroup
        ? groupTime
        : reason == null
        ? null
        : strings.chatReason(reason.name);
    return Row(
      spacing: AppSpacing.smallMedium,
      children: [
        if (!isGroup) Avatar(photo: person?.photo?.small, size: _face),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  conversation.name(strings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (isGroup
                              ? AppTypography.title3.withWeight(FontWeight.w700)
                              : AppTypography.headline)
                          .style(Theme.of(context).colorScheme.onSurface),
                ),
              ),
              if (below != null)
                Text(
                  below,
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
