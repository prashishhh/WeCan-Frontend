import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_menu.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_list_controller.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_controller.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// What the person can do about a whole chat, the same in the list and on
/// its page: mute, leave, report and block.
mixin ChatActions<T extends ConsumerStatefulWidget>
    on ActionRunner<T>, PersonSafety<T> {
  void open(HomeDestination destination);

  /// Called once the person is no longer in the chat.
  void chatLeft(String conversationId);

  /// Called after the phone was silenced for the chat, or no longer is.
  Future<void> chatMuted(String conversationId);

  @override
  void finishProfile() => open(const FinishProfileDestination());

  AppLocalizations get _strings => AppLocalizations.of(context);

  /// Opens the menu and does what was chosen. [role] is the person's part
  /// in the activity of a group, where the page knows it already.
  Future<void> openChatMenu(Conversation chat, {PlanRole? role}) async {
    if (isBusy) return;
    final part = role ?? await _roleIn(chat);
    if (!mounted) return;
    final option = await showChatMenu(
      context,
      chat: chat,
      isOpen: chat.isOpenAt(ref.read(currentTimeProvider)),
      role: part,
    );
    if (!mounted) return;
    switch (option) {
      case ChatOption.profile:
        open(RefDestination(ItemRef(ItemType.person, chat.person!.userId)));
      case ChatOption.plan:
        open(RefDestination(chat.activity!));
      case ChatOption.people:
        open(PlanPartDestination(chat.activity!, PlanPart.going));
      case ChatOption.mute:
        await _mute(chat);
      case ChatOption.leaveChat:
        await leaveChat(chat);
      case ChatOption.leaveActivity:
        await _leaveActivity(chat);
      case ChatOption.report:
        await _report(chat);
      case ChatOption.block:
        await blockPerson(chat.person!.name, chat.person!.userId);
      case null:
        break;
    }
  }

  /// The list of chats does not say who hosts an activity. Without an
  /// answer the menu leaves out what depends on it.
  Future<PlanRole?> _roleIn(Conversation chat) async {
    final activity = chat.activity;
    if (activity == null) return null;
    try {
      final page = await ref.read(itemRepositoryProvider).page(activity);
      return switch (page.details) {
        ActivityDetails(:final role) => role,
        _ => null,
      };
    } on AppException {
      return null;
    }
  }

  Future<void> _mute(Conversation chat) async {
    final muted = !chat.isMuted;
    final done = await run(
      () => ref.read(chatRepositoryProvider).setMuted(chat.id, muted: muted),
    );
    if (!done || !mounted) return;
    say(muted ? _strings.chatMuted : _strings.chatUnmuted);
    await chatMuted(chat.id);
  }

  /// Leaves a chat of two people, or the closed one of a group, after
  /// asking.
  Future<void> leaveChat(Conversation chat) async {
    final isOpen = chat.isOpenAt(ref.read(currentTimeProvider));
    final sure = await showConfirmSheet(
      context,
      title: chat.person == null
          ? _strings.chatLeaveGroupTitle
          : _strings.chatLeaveTitle(chat.name(_strings)),
      message: !isOpen
          ? _strings.chatLeaveClosedBody
          : chat.isConnected
          ? _strings.chatLeaveConnectedBody
          : _strings.chatLeaveBody,
      confirmLabel: _strings.chatLeave,
      cancelLabel: _strings.chatStay,
    );
    if (!sure || !mounted) return;
    final left = await run(
      () => ref.read(chatRepositoryProvider).leave(chat.id),
    );
    if (left) _afterLeaving(chat);
  }

  /// The chat of a group goes with the seat.
  Future<void> _leaveActivity(Conversation chat) async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.chatLeaveActivityTitle,
      message: _strings.chatLeaveActivityBody,
      confirmLabel: _strings.chatLeaveActivity,
      cancelLabel: _strings.chatStay,
    );
    if (!sure || !mounted) return;
    final left = await run(
      () => ref.read(itemRepositoryProvider).leave(chat.activity!),
    );
    if (!left) return;
    ref
      ..invalidate(itemControllerProvider(chat.activity!))
      ..invalidate(homeControllerProvider)
      ..invalidate(plansProvider)
      ..invalidate(plansToAnswerProvider);
    _afterLeaving(chat);
  }

  void _afterLeaving(Conversation chat) {
    if (ref.read(chatListProvider.exists)) {
      ref.read(chatListProvider.notifier).drop(chat.id);
    }
    chatLeft(chat.id);
  }

  Future<void> _report(Conversation chat) async {
    if (chat.activity case final activity?) {
      final reason = await chooseReportReason(context, type: ItemType.activity);
      if (reason == null || !mounted) return;
      final sent = await run(
        () => ref.read(safetyRepositoryProvider).report(activity, reason),
      );
      if (sent && mounted) say(_strings.reportSent);
      return;
    }
    final person = ItemRef(ItemType.person, chat.person!.userId);
    await reportPerson(
      (reason) => ref.read(safetyRepositoryProvider).report(person, reason),
    );
  }
}
