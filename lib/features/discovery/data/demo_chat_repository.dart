import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_now_repository.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';

/// Sample chats for the demo. Whoever the person meets writes first and
/// answers a few times. Nothing leaves the phone.
final class DemoChatRepository implements ChatRepository {
  DemoChatRepository(this._discovery) {
    if (_discovery.isNewcomer) return;
    _tellAboutYesterday();
  }

  final DemoDiscoveryRepository _discovery;
  final _signals = StreamController<String>.broadcast();

  DemoParticipation get _state => _discovery.participation;

  /// How long a chat takes messages after the meeting.
  static const _openAfterMeeting = Duration(hours: 24);

  static const _pageSize = 30;
  static const _answersAfter = Duration(seconds: 2);
  static const _greeting = 'Hi! Nice that it works out. Where shall we meet?';
  static const _answers = [
    'Sounds good to me.',
    'Perfect, see you there!',
    'I have a blue jacket on.',
  ];
  static const _groupGreeting =
      'Welcome! I will write here if anything changes.';
  static const _yesterday = [
    (isMine: false, text: 'Hi! Tea by the river at four?'),
    (isMine: true, text: 'Yes, see you at the steps'),
    (isMine: false, text: 'Great, I have a blue jacket on'),
    (isMine: true, text: 'That was fun, thanks for the tea!'),
    (isMine: false, text: 'Same here. Let us do it again soon'),
  ];

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  void _tellAboutYesterday() {
    final now = _discovery.clock();
    final start = now.subtract(const Duration(hours: 29));
    final chat = _state.chats[DemoChat.earlierFriend] = DemoChat()
      ..meetingEndsAt = now.subtract(const Duration(hours: 26))
      ..readUpTo = _yesterday.length - 1;
    for (final (index, one) in _yesterday.indexed) {
      _add(
        DemoChat.earlierFriend,
        chat,
        one.text,
        isMine: one.isMine,
        // The last two were written after the meeting.
        at: index < 3
            ? start.add(Duration(minutes: index))
            : now.subtract(Duration(hours: 3, minutes: 4 - index)),
      );
    }
  }

  ChatMessage _add(
    String userId,
    DemoChat chat,
    String text, {
    required bool isMine,
    String? senderName,
    DateTime? at,
  }) {
    final sequence = chat.messages.length + 1;
    final message = ChatMessage(
      id: '$userId-$sequence',
      sequence: sequence,
      isMine: isMine,
      sentAt: at ?? _discovery.clock(),
      text: text,
      senderName: senderName,
    );
    chat.messages.add(message);
    return message;
  }

  /// The chat after the usual wait. A new one begins with a greeting.
  Future<DemoChat> _chat(String userId) async {
    await Future<void>.delayed(_discovery.delay);
    if (_groupOf(userId) case final plan?) return _groupChat(plan);
    final chat = _state.chats[userId];
    if (chat == null || _state.blocked.contains(userId)) throw _gone;
    if (chat.messages.isEmpty) _add(userId, chat, _greeting, isMine: false);
    return chat;
  }

  /// The activity whose people share the chat, or null for two people.
  OwnPlan? _groupOf(String conversationId) =>
      DemoOwnPlans(_discovery).ofChat(conversationId);

  /// Who writes in the group chat of [plan]: its host, or somebody who
  /// joined the person's own activity.
  static String _writerIn(OwnPlan plan) =>
      plan.role.isOwn ? 'Asha' : plan.hostName ?? 'Asha';

  DemoChat _groupChat(OwnPlan plan) {
    final id = plan.conversationId!;
    final chat = _state.chats[id] ??= DemoChat();
    if (chat.messages.isEmpty) {
      _add(
        id,
        chat,
        plan.role.isOwn ? _answers[1] : _groupGreeting,
        isMine: false,
        senderName: _writerIn(plan),
      );
    }
    return chat;
  }

  DateTime? _closesAt(DemoChat chat) =>
      chat.meetingEndsAt?.add(_openAfterMeeting);

  bool _canSend(String userId, DemoChat chat) =>
      _state.connected.contains(userId) ||
      _groupOf(userId) != null ||
      (_closesAt(chat)?.isAfter(_discovery.clock()) ?? false);

  @override
  Stream<void> changes(String conversationId) =>
      _signals.stream.where((id) => id == conversationId);

  @override
  Future<Conversation> conversation(String conversationId) async {
    final chat = await _chat(conversationId);
    final unread = chat.messages
        .where((one) => !one.isMine && one.sequence > chat.readUpTo)
        .length;
    if (_groupOf(conversationId) case final plan?) {
      return Conversation(
        id: conversationId,
        isGroup: true,
        groupTitle: plan.title,
        canSend: true,
        unread: unread,
      );
    }
    final isConnected = _state.connected.contains(conversationId);
    final canSend = _canSend(conversationId, chat);
    return Conversation(
      id: conversationId,
      person: DemoNowRepository.person(_discovery, conversationId),
      reasons: [
        ChatReason.nowInvitation,
        if (isConnected) ChatReason.connection,
      ],
      canSend: canSend,
      closesAt: canSend && !isConnected ? _closesAt(chat) : null,
      unread: unread,
    );
  }

  @override
  Future<MessagePage> messages(
    String conversationId, {
    int? before,
    int? after,
  }) async {
    final all = (await _chat(conversationId)).messages;
    if (after != null) {
      return (
        messages: all.where((one) => one.sequence > after).toList(),
        hasMore: false,
      );
    }
    final older = before == null
        ? all.toList()
        : all.where((one) => one.sequence < before).toList();
    final skipped = older.length > _pageSize ? older.length - _pageSize : 0;
    return (messages: older.sublist(skipped), hasMore: skipped > 0);
  }

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String clientMessageId,
    required String text,
  }) async {
    final chat = await _chat(conversationId);
    if (chat.sent[clientMessageId] case final sent?) return sent;
    if (!_canSend(conversationId, chat)) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 409,
        code: 'conversation_closed',
      );
    }
    final message = _add(conversationId, chat, text, isMine: true);
    chat
      ..sent[clientMessageId] = message
      ..readUpTo = message.sequence;
    final answers = chat.sent.length - 1;
    if (answers < _answers.length) {
      Timer(_answersAfter, () {
        if (_state.blocked.contains(conversationId)) return;
        final group = _groupOf(conversationId);
        _add(
          conversationId,
          chat,
          _answers[answers],
          isMine: false,
          senderName: group == null ? null : _writerIn(group),
        );
        _signals.add(conversationId);
      });
    }
    return message;
  }

  @override
  Future<void> markRead(String conversationId, {required int sequence}) async {
    final chat = await _chat(conversationId);
    if (sequence > chat.readUpTo) chat.readUpTo = sequence;
    if (conversationId == DemoChat.earlierFriend &&
        chat.readUpTo >= chat.messages.length) {
      _state.unread.remove(DemoParticipation.messageNotification);
    }
  }

  @override
  Future<NowContact> connect(String userId) async {
    await Future<void>.delayed(_discovery.delay);
    if (_state.blocked.contains(userId)) throw _gone;
    final contact = _state.contactWith(
      userId,
      asksFirst: DemoItemRepository.asksFirst,
    );
    if (contact.requestId != null || _state.connected.contains(userId)) {
      return contact;
    }
    _state.asked.add(ItemRef(ItemType.person, userId));
    return _state.contactWith(userId, asksFirst: DemoItemRepository.asksFirst);
  }
}
