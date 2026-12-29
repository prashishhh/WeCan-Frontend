import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_contact.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_controller.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_composer.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_header.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_messages.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_skeleton.dart';
import 'package:we_can/features/discovery/presentation/chat/widgets/chat_status.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/answer_sheet.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/safety/safety_sheets.dart';

/// One chat: its messages, until when it takes new ones, and the field to
/// write in. After that time it can still be read.
class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({
    required this.conversationId,
    required this.onOpenProfile,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String conversationId;

  /// Called with the id of the other person.
  final ValueChanged<String> onOpenProfile;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage>
    with ActionRunner, PersonSafety, NowSafety {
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

  @override
  void close() => widget.onBack();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() {
    ref.invalidate(chatContactProvider(widget.conversationId));
    return _controller.catchUp();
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
      () => ref
          .read(itemRepositoryProvider)
          .answerConnectionRequest(requestId, accept: accept),
    );
    if (!mounted) return;
    setState(() => _asked = null);
    if (answered && accept) unawaited(AppHaptics.success());
    await reload();
  }

  Future<void> _openMenu(NowPerson person) async {
    final choice = await showSafetyMenu(
      context,
      title: person.name,
      type: ItemType.person,
      message: AppLocalizations.of(context).chatMenuBody,
    );
    if (!mounted) return;
    switch (choice) {
      case SafetyChoice.report:
        final target = ItemRef(ItemType.person, person.userId);
        await reportPerson(
          (reason) => ref.read(safetyRepositoryProvider).report(target, reason),
        );
      case SafetyChoice.block:
        await blockPerson(person.name, person.userId);
      case null:
        break;
    }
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
    final data = state.value;
    return Scaffold(
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: AppSpacing.smallMedium),
        child: Column(
          children: [
            ChatHeader(
              conversation: data?.conversation,
              onBack: widget.onBack,
              onOpenProfile: widget.onOpenProfile,
              onMore: () {
                if (data?.conversation.person case final person?) {
                  unawaited(_openMenu(person));
                }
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
          onFinishProfile: widget.onFinishProfile,
        ),
      },
    );
  }

  Widget _chat(ChatData data) {
    final conversation = data.conversation;
    final isOpen = conversation.isOpenAt(ref.watch(currentTimeProvider));
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return LayoutBuilder(
      builder: (context, box) {
        final isTight =
            box.maxHeight < _lowPage ||
            MediaQuery.textScalerOf(context).scale(1) >= _largeText;
        final status = ChatStatus.isNeeded(conversation, isOpen: isOpen)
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
                onReport: (message) => unawaited(_reportMessage(message)),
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
