import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';

enum ChatOption {
  profile,
  plan,
  people,
  mute,
  report,
  block,
  leaveChat,
  leaveActivity,
}

/// What the person can do about a whole chat. Null when they closed it.
///
/// [role] says how they stand with the activity of a group, or null when
/// that is not known.
Future<ChatOption?> showChatMenu(
  BuildContext context, {
  required Conversation chat,
  required bool isOpen,
  PlanRole? role,
}) => _showOptions(
  context,
  title: (strings) => chat.name(strings),
  message: (strings) => chat.person == null ? null : strings.chatMenuBody,
  options: (strings) => [
    if (chat.person != null)
      (ChatOption.profile, strings.meetSeeProfile, false),
    if (chat.activityId != null) ...[
      (ChatOption.plan, strings.chatSeePlan, false),
      if (role?.isIn ?? false)
        (ChatOption.people, strings.chatWhoIsGoing, false),
    ],
    (
      ChatOption.mute,
      chat.isMuted ? strings.chatUnmute : strings.chatMute,
      false,
    ),
    if (!chat.isGroup || !isOpen)
      (ChatOption.leaveChat, strings.chatLeave, false),
    if (chat.person != null) ...[
      (ChatOption.report, strings.reportAction, false),
      (ChatOption.block, strings.blockAction, true),
    ],
    if (chat.activityId != null && !(role?.isOwn ?? false))
      (ChatOption.report, strings.chatReportActivity, false),
    // The host cannot leave. They cancel on the page of the activity.
    if (chat.isGroup && isOpen && role == PlanRole.accepted)
      (ChatOption.leaveActivity, strings.chatLeaveActivity, true),
  ],
);

enum MessageOption { profile, report, block, delete }

/// What the person can do about one message. Null when they closed it.
Future<MessageOption?> showMessageMenu(
  BuildContext context, {
  required ChatMessage message,
  required bool hasProfile,
}) => _showOptions(
  context,
  title: (strings) => message.isMine
      ? strings.chatYourMessage
      : message.senderName ?? strings.chatDeletedPerson,
  message: (_) => message.text,
  options: (strings) => [
    if (message.isMine)
      (MessageOption.delete, strings.chatDeleteMessage, true)
    else ...[
      if (hasProfile) (MessageOption.profile, strings.meetSeeProfile, false),
      (MessageOption.report, strings.chatReportMessage, false),
      if (message.senderId != null)
        (
          MessageOption.block,
          strings.chatBlock(message.senderName ?? ''),
          true,
        ),
    ],
  ],
);

/// Options as words, each with whether it is red.
Future<T?> _showOptions<T>(
  BuildContext context, {
  required String Function(AppLocalizations strings) title,
  required String? Function(AppLocalizations strings) message,
  required List<(T, String, bool)> Function(AppLocalizations strings) options,
}) => showAppSheet<T>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: title(strings),
      message: message(strings),
      children: [
        for (final (option, label, isDanger) in options(strings))
          SheetRow(
            label: label,
            isDanger: isDanger,
            onTap: () => Navigator.of(context).pop(option),
          ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.cancel,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  },
);
