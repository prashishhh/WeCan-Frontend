import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_actions.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_contact.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_controller.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_group.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_menu.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_words.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_composer.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_group_parts.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_header.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_messages.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_skeleton.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_status.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_list_controller.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/people/answer_sheet.dart';
import 'package:we_can/features/discovery/presentation/people/people_changes.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// One chat: its messages, until when it takes new ones, and the field to
/// write in. After that time it can still be read.
class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({
    required this.conversationId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String conversationId;

  /// Opens a screen over the chat.
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage>
    with ActionRunner, PersonSafety, NowSafety, ChatActions {
  final _draft = TextEditingController();
  late final AppLifecycleListener _lifecycle;

  /// How the two stand after the person asked to connect here. The server
  /// may no longer list the meeting that would say so.
  NowContact? _asked;

  /// Under this height, or with text this large, the line about the closing
  /// time scrolls with the messages instead of taking their room.
  static const _lowPage = 480.0;
  static const _largeText = 1.3;
  static const _fieldLines = 5;
  static const _fewFieldLines = 2;

  ChatController get _controller =>
      ref.read(chatControllerProvider(widget.conversationId).notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(reload()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _draft.dispose();
    super.dispose();
  }

  Conversation? get _chatNow => ref
      .read(chatControllerProvider(widget.conversationId))
      .value
      ?.conversation;

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void chatLeft(String conversationId) => widget.onBack();

  @override
  Future<void> chatMuted(String conversationId) => _controller.catchUp();

  @override
  void afterBlock(String userId) {
    personLeft(ref, userId);
    if (ref.read(chatListProvider.exists)) ref.invalidate(chatListProvider);
    super.afterBlock(userId);
  }

  /// A group goes on without the person who was blocked. Their messages are
  /// no longer in it.
  @override
  void close() {
    if (!(_chatNow?.isGroup ?? false)) {
      widget.onBack();
      return;
    }
    _reloadGroup();
    ref.invalidate(chatControllerProvider(widget.conversationId));
  }

  void _reloadGroup() {
    final activityId = _chatNow?.activityId;
    if (activityId == null) return;
    ref
      ..invalidate(chatActivityProvider(activityId))
      ..invalidate(chatMembersProvider(activityId));
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() {
    ref.invalidate(chatContactProvider(widget.conversationId));
    _reloadGroup();
    return _controller.readAgain();
  }

  void _send(String text) {
    _draft.clear();
    unawaited(AppHaptics.tap());
    unawaited(_report(_controller.send(text), text: text));
  }

  /// Explains why a message was not taken. A lost connection needs no
  /// words here, because the message itself says that it was not sent. A
  /// [text] that cannot be sent goes back into the field.
  Future<void> _report(Future<void> sending, {required String text}) async {
    try {
      await sending;
    } on AppException catch (error) {
      if (!mounted) return;
      switch (error) {
        case AppException(code: 'invalid_message'):
          // Before whatever was written since.
          _draft.text = [
            text,
            if (_draft.text.isNotEmpty) _draft.text,
          ].join('\n');
          say(AppLocalizations.of(context).chatTextRefused);
        case AppException(code: 'conversation_closed') ||
            AppException(
              failure: AppFailure.networkUnavailable || AppFailure.timeout,
            ):
          break;
        default:
          await explain(error);
      }
    }
  }

  Future<void> _openNotSent(
    OutgoingMessage message, {
    required bool isOpen,
  }) async {
    final strings = AppLocalizations.of(context);
    final sendAgain = await showAppSheet<bool>(
      context,
      builder: (context) => SheetBody(
        title: strings.chatNotSentTitle,
        children: [
          if (isOpen) ...[
            WeCanButton(
              label: strings.chatSendAgain,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.small),
          ],
          WeCanButton(
            label: strings.chatDiscard,
            kind: WeCanButtonKind.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (sendAgain == null || !mounted) return;
    if (!sendAgain) {
      _controller.discard(message);
      return;
    }
    await _report(_controller.sendAgain(message), text: message.text);
  }

  Future<void> _connect(NowPerson person) async {
    final connected = await run(() async {
      _asked = await ref.read(chatRepositoryProvider).connect(person.userId);
    });
    if (!connected) return;
    unawaited(AppHaptics.success());
    await reload();
  }

  Future<void> _answer(NowPerson person, String requestId) async {
    final accept = await showAnswerSheet(
      context,
      name: person.name,
      message: AppLocalizations.of(context).chatAnswerBody,
    );
    if (accept == null || !mounted) return;
    final answered = await run(
      () => answerRequest(ref, requestId, accept: accept),
    );
    if (!mounted) return;
    setState(() => _asked = null);
    if (answered && accept) unawaited(AppHaptics.success());
    await reload();
  }

  /// Between two people the only thing to do about a message of the other
  /// one is to report it, so no menu stands in between.
  Future<void> _holdMessage(ChatMessage message, ChatData data) async {
    if (!message.isMine && !data.conversation.isGroup) {
      await _reportMessage(message);
      return;
    }
    final senderId = message.senderId;
    final option = await showMessageMenu(
      context,
      message: message,
      hasProfile: senderId != null && _isVisible(senderId, data.conversation),
    );
    if (!mounted) return;
    switch (option) {
      case MessageOption.profile:
        open(RefDestination(ItemRef(ItemType.person, senderId!)));
      case MessageOption.report:
        await _reportMessage(message);
      case MessageOption.block:
        await blockPerson(message.senderName ?? '', senderId!);
      case MessageOption.delete:
        await _delete(message);
      case null:
        break;
    }
  }

  /// A member without a username does not appear in People, so nobody can
  /// open their page.
  bool _isVisible(String userId, Conversation conversation) {
    final activityId = conversation.activityId;
    if (activityId == null) return true;
    final members = ref.read(chatMembersProvider(activityId)).value ?? const [];
    return members
        .where((one) => one.userId == userId)
        .every((one) => one.username != null);
  }

  Future<void> _delete(ChatMessage message) async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.chatDeleteTitle,
      message: strings.chatDeleteBody,
      confirmLabel: strings.chatDeleteConfirm,
      cancelLabel: strings.chatDeleteKeep,
    );
    if (!sure || !mounted) return;
    await run(() => _controller.delete(message));
  }

  Future<void> _reportMessage(ChatMessage message) => reportPerson(
    (reason) =>
        ref.read(safetyRepositoryProvider).reportMessage(message.id, reason),
  );

  @override
  Widget build(BuildContext context) {
    final provider = chatControllerProvider(widget.conversationId);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      } else if (next.hasValue && !next.isLoading) {
        unawaited(_controller.markRead());
      }
    });
    final state = ref.watch(provider);
    final isGone = switch (state.error) {
      AppException(failure: AppFailure.notFound) => true,
      _ => false,
    };
    final data = isGone ? null : state.value;
    final activityId = data?.conversation.activityId;
    final activity = activityId == null
        ? null
        : ref.watch(chatActivityProvider(activityId)).value;
    return Scaffold(
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: AppSpacing.smallMedium),
        child: Column(
          children: [
            ChatHeader(
              conversation: data?.conversation,
              onBack: widget.onBack,
              groupTime: activity == null ? null : _timeOf(activity),
              onOpenProfile: (userId) =>
                  open(RefDestination(ItemRef(ItemType.person, userId))),
              onMore: () {
                if (data == null) return;
                unawaited(
                  openChatMenu(data.conversation, role: activity?.role),
                );
              },
            ),
            Expanded(
              child: data != null
                  ? _chat(data)
                  : state.hasError && !state.isLoading
                  ? _problem(state.error)
                  : const ChatSkeleton(),
            ),
          ],
        ),
      ),
    );
  }

  /// "Saturday, 7:00 PM", and afterwards "Was on Saturday".
  String _timeOf(ActivityDetails activity) {
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final strings = text.strings;
    if (activity.status == PlanStatus.cancelled) {
      return strings.chatGroupCancelled;
    }
    final startsAt = activity.item.startsAt;
    if (activity.endsAt.isAfter(ref.watch(currentTimeProvider))) {
      return text.dayAndTime(startsAt);
    }
    return switch (text.today.difference(NepalTime.dayOf(startsAt)).inDays) {
      <= 0 => strings.chatGroupWasToday,
      1 => strings.chatGroupWasYesterday,
      _ => strings.chatGroupWas(chatWhen(startsAt, text)),
    };
  }

  Widget _problem(Object? error) {
    final strings = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenEdge),
      child: switch (error) {
        AppException(failure: AppFailure.notFound) => PageMessage(
          title: strings.itemGoneTitle,
          message: strings.itemGoneBody,
        ),
        _ => LoadProblem(
          error: error,
          onRetry: () =>
              ref.invalidate(chatControllerProvider(widget.conversationId)),
          onFinishProfile: finishProfile,
        ),
      },
    );
  }

  Widget _chat(ChatData data) {
    final conversation = data.conversation;
    final now = ref.watch(currentTimeProvider);
    final isOpen = conversation.isOpenAt(now);
    final activityId = conversation.activityId;
    final members = !conversation.isGroup
        ? null
        : activityId == null
        ? const <PlanPerson>[]
        : ref.watch(chatMembersProvider(activityId)).value;
    final typists = ref.watch(chatTypingProvider)[conversation.id];
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return LayoutBuilder(
      builder: (context, box) {
        final isTight =
            box.maxHeight < _lowPage ||
            MediaQuery.textScalerOf(context).scale(1) >= _largeText;
        final status = conversation.isGroup
            ? ChatGroupStatus.isNeeded(conversation, isOpen: isOpen, now: now)
                  ? ChatGroupStatus(
                      conversation: conversation,
                      isOpen: isOpen,
                      text: text,
                      onLeave: isBusy
                          ? null
                          : () => unawaited(leaveChat(conversation)),
                    )
                  : null
            : ChatStatus.isNeeded(conversation, isOpen: isOpen)
            ? _status(data, text, isOpen: isOpen, isStacked: isTight)
            : null;
        return Column(
          children: [
            Expanded(
              child: ChatMessages(
                data: data,
                isOpen: isOpen,
                text: text,
                onLoadOlder: ({again = false}) =>
                    unawaited(_controller.loadOlder(again: again)),
                onHold: (message) => unawaited(_holdMessage(message, data)),
                typists: isOpen ? typists ?? const [] : const [],
                members: members,
                onNotSent: (message) =>
                    unawaited(_openNotSent(message, isOpen: isOpen)),
                footer: isTight ? status : null,
              ),
            ),
            if (!isTight) ?status,
            if (isOpen)
              ChatComposer(
                controller: _draft,
                maxLines: isTight ? _fewFieldLines : _fieldLines,
                onSend: _send,
                onTyping: _controller.typing,
              ),
          ],
        );
      },
    );
  }

  /// Null once the two are connected and the chat is read again to say so.
  Widget? _status(
    ChatData data,
    DiscoveryText text, {
    required bool isOpen,
    required bool isStacked,
  }) {
    final person = data.conversation.person;
    final loaded = ref.watch(chatContactProvider(widget.conversationId));
    final contact =
        _asked ?? loaded.value ?? (state: ContactState.none, requestId: null);
    if (isOpen && contact.state == ContactState.connected) return null;
    final requestId = contact.requestId;
    final canPress = !isBusy && (_asked != null || !loaded.isLoading);
    return ChatStatus(
      conversation: data.conversation,
      isOpen: isOpen,
      isStacked: isStacked,
      contact: contact.state,
      text: text,
      onConnect: person == null || !canPress
          ? null
          : () => unawaited(_connect(person)),
      onAnswer: person == null || requestId == null || !canPress
          ? null
          : () => unawaited(_answer(person, requestId)),
    );
  }
}
