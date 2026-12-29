import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_now_repository.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// What is written in a sample chat, and by whom. Null is the person
/// themselves.
typedef _Line = ({String? by, String text});

/// Sample chats for the demo. Whoever the person meets writes first and
/// answers a few times. Nothing leaves the phone.
final class DemoChatRepository implements ChatRepository {
  DemoChatRepository(this._discovery) : _groups = DemoGroups(_discovery) {
    if (_discovery.isNewcomer) return;
    _tellAboutYesterday();
    _tellAboutFriends();
    _tellAboutGroups();
  }

  final DemoDiscoveryRepository _discovery;
  final DemoGroups _groups;
  final _signals = StreamController<ChatSignal>.broadcast();

  DemoParticipation get _state => _discovery.participation;

  /// How long a chat takes messages after the meeting.
  static const _openAfterMeeting = Duration(hours: 24);

  /// How long that of a group does after the activity.
  static const _openAfterActivity = Duration(days: 7);

  static const _pageSize = 30;
  static const _typesAfter = Duration(milliseconds: 600);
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

  /// What people wrote before an activity, and after one.
  static const _before = <_Line>[
    (by: 'suman', text: 'I bring something to drink'),
    (by: null, text: 'Great, then I bring snacks'),
    (by: 'riya', text: 'Can I come a little later?'),
    (by: 'riya', text: 'Around half an hour'),
  ];
  static const _after = <_Line>[
    (by: 'riya', text: 'That was so much fun'),
    (by: null, text: 'It really was'),
    (by: 'suman', text: 'Same time next week?'),
  ];

  static const _cancelled = <_Line>[
    (by: 'suman', text: 'Too much wind today. Sorry, everybody!'),
  ];

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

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
        by: one.isMine ? null : DemoChat.earlierFriend,
        // The last two were written after the meeting.
        at: index < 3
            ? start.add(Duration(minutes: index))
            : now.subtract(Duration(hours: 3, minutes: 4 - index)),
      );
    }
  }

  void _tellAboutFriends() {
    _tell(
      'riya',
      const [
        (by: null, text: 'Try the bakery by the bridge'),
        (by: 'riya', text: 'That bakery was so good'),
      ],
      ago: const Duration(minutes: 25),
      unread: 1,
    );
    _tell('suman', const [
      (by: 'suman', text: 'The pitch by the school is free on Sundays'),
      (by: null, text: 'Thanks for the football tip'),
    ], ago: const Duration(days: 2)).isMuted = true;
    _tell('sunita', const [
      (by: 'sunita', text: 'See you at the next one'),
    ], ago: const Duration(days: 15));
  }

  void _tellAboutGroups() {
    final now = _discovery.clock();
    for (final plan in _groupPlans) {
      final isOver = !plan.endsAt.isAfter(now);
      _tell(
        plan.conversationId!,
        plan.status == PlanStatus.cancelled
            ? _cancelled
            : isOver
            ? _after
            : _before,
        ago: isOver
            ? now.difference(plan.endsAt.add(const Duration(hours: 2)))
            : const Duration(hours: 1),
        unread: plan.id == DemoParticipation.joinedBefore ? 2 : 0,
      );
    }
  }

  DemoChat _tell(
    String id,
    List<_Line> lines, {
    required Duration ago,
    int unread = 0,
  }) {
    final chat = _state.chats[id] = DemoChat();
    final last = _discovery.clock().subtract(ago);
    for (final (index, line) in lines.indexed) {
      _add(
        id,
        chat,
        line.text,
        by: line.by,
        at: last.subtract(Duration(minutes: 2 * (lines.length - 1 - index))),
      );
    }
    return chat..readUpTo = lines.length - unread;
  }

  /// Adds a message of [by], or of the person when that is null.
  ChatMessage _add(
    String conversationId,
    DemoChat chat,
    String text, {
    required String? by,
    DateTime? at,
  }) {
    final sequence = chat.messages.length + 1;
    final message = ChatMessage(
      id: '$conversationId-$sequence',
      sequence: sequence,
      isMine: by == null,
      sentAt: at ?? _discovery.clock(),
      text: text,
      senderId: by ?? DemoGroups.own,
      senderName: _groups.person(by ?? DemoGroups.own).name,
    );
    chat.messages.add(message);
    return message;
  }

  /// The chat as it stands. The chat of a meeting begins with a greeting;
  /// that of a connection is empty.
  DemoChat _find(String id) {
    if (_groupOf(id) case final plan?) return _groupChat(plan);
    final since = _state.connected[id];
    final chat = since != null
        ? _state.chats[id] ??= DemoChat(openedAt: since)
        : _state.chats[id];
    if (chat == null || chat.wasLeft || _state.blocked.contains(id)) {
      throw _gone;
    }
    if (chat.messages.isEmpty && chat.meetingEndsAt != null) {
      _add(id, chat, _greeting, by: id);
    }
    return chat;
  }

  /// The same after the usual wait.
  Future<DemoChat> _chat(String id) async {
    await Future<void>.delayed(_discovery.delay);
    return _find(id);
  }

  /// The person's activities that have a group chat.
  Iterable<OwnPlan> get _groupPlans => [
    for (final period in PlanPeriod.values)
      ...DemoOwnPlans(_discovery).of(PlanType.activity, period),
  ].where((plan) => plan.conversationId != null);

  /// The activity whose people share the chat, or null for two people.
  OwnPlan? _groupOf(String conversationId) =>
      DemoOwnPlans(_discovery).ofChat(conversationId);

  /// Who writes in the group chat of [plan]: its host, or somebody who
  /// joined the person's own activity.
  static String _writerIn(OwnPlan plan) =>
      plan.role.isOwn ? 'riya' : (plan.hostName ?? 'Asha').toLowerCase();

  DemoChat _groupChat(OwnPlan plan) {
    final id = plan.conversationId!;
    final chat = _state.chats[id] ??= DemoChat(openedAt: _discovery.clock());
    if (chat.wasLeft) throw _gone;
    // Nobody else is in an activity that was just made.
    if (chat.messages.isEmpty && !plan.role.isOwn) {
      _add(id, chat, _groupGreeting, by: _writerIn(plan));
    }
    return chat;
  }

  /// When [chat] stops taking messages, or null when no end is set.
  DateTime? _closesAt(String id, DemoChat chat) {
    if (_groupOf(id) case final plan?) {
      return plan.endsAt.add(_openAfterActivity);
    }
    return _state.connected.containsKey(id) || chat.isFromApplication
        ? null
        : chat.meetingEndsAt?.add(_openAfterMeeting);
  }

  bool _canSend(String id, DemoChat chat) =>
      chat.isFromApplication ||
      (_closesAt(id, chat)?.isAfter(_discovery.clock()) ??
          _state.connected.containsKey(id));

  Conversation _show(String id, DemoChat chat) {
    final plan = _groupOf(id);
    final canSend = _canSend(id, chat);
    final messages = _readable(chat);
    final last = messages.lastOrNull;
    return Conversation(
      id: id,
      isGroup: plan != null,
      groupTitle: plan?.title,
      activityId: plan?.id,
      person: plan != null ? null : _person(id),
      reasons: [
        if (chat.meetingEndsAt != null) ChatReason.nowInvitation,
        if (chat.isFromApplication) ChatReason.application,
        if (_state.connected.containsKey(id)) ChatReason.connection,
      ],
      canSend: canSend,
      closesAt: canSend ? _closesAt(id, chat) : null,
      unread: messages
          .where(
            (one) =>
                !one.isMine && !one.isDeleted && one.sequence > chat.readUpTo,
          )
          .length,
      lastMessage: last,
      lastActivityAt: last?.sentAt ?? chat.openedAt ?? _discovery.clock(),
      isMuted: chat.isMuted,
    );
  }

  /// Two people with a block do not read each other, also in a group.
  List<ChatMessage> _readable(DemoChat chat) => [
    for (final one in chat.messages)
      if (!_state.blocked.contains(one.senderId)) one,
  ];

  NowPerson _person(String id) {
    final person = _groups.person(id);
    return NowPerson(
      userId: id,
      name: person.name,
      username: person.username ?? id,
      photo: person.photo,
    );
  }

  @override
  Stream<ChatSignal> get signals => _signals.stream;

  @override
  Future<ListPage<Conversation>> conversations({String? cursor}) async {
    await Future<void>.delayed(_discovery.delay);
    final all = <Conversation>[];
    for (final id in {
      ..._state.connected.keys,
      ..._state.chats.keys,
      for (final plan in _groupPlans) plan.conversationId!,
    }) {
      try {
        all.add(_show(id, _find(id)));
      } on AppException {
        // The person left it, or the two are not in contact.
      }
    }
    all.sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    final start = int.tryParse(cursor ?? '') ?? 0;
    final end = start + ListPage.size;
    return ListPage(
      all.skip(start).take(ListPage.size).toList(),
      nextCursor: end < all.length ? '$end' : null,
    );
  }

  @override
  Future<Conversation> conversation(String conversationId) async =>
      _show(conversationId, await _chat(conversationId));

  @override
  Future<MessagePage> messages(
    String conversationId, {
    int? before,
    int? after,
  }) async {
    final all = _readable(await _chat(conversationId));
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
      throw _refuse('conversation_closed');
    }
    final message = _add(conversationId, chat, text, by: null);
    chat
      ..sent[clientMessageId] = message
      ..readUpTo = message.sequence;
    _signals.add(ChatChanged(conversationId));
    final answers = chat.sent.length - 1;
    if (answers < _answers.length) {
      _answer(conversationId, chat, _answers[answers]);
    }
    return message;
  }

  /// Somebody types for a moment and then writes [text]. Nobody does in an
  /// activity that is only the person's own so far.
  void _answer(String conversationId, DemoChat chat, String text) {
    final plan = _groupOf(conversationId);
    if (plan != null && plan.role.isOwn && (plan.going ?? 0) < 2) return;
    final writer = plan == null ? conversationId : _writerIn(plan);
    bool isGone() => _state.blocked.contains(writer) || chat.wasLeft;
    Timer(_typesAfter, () {
      if (isGone()) return;
      _signals.add(
        ChatTyping(
          conversationId: conversationId,
          userId: writer,
          name: _groups.person(writer).name,
        ),
      );
    });
    Timer(_answersAfter, () {
      if (isGone()) return;
      _add(conversationId, chat, text, by: writer);
      _signals.add(ChatChanged(conversationId));
    });
  }

  @override
  Future<void> markRead(String conversationId, {required int sequence}) async {
    final chat = await _chat(conversationId);
    if (sequence > chat.readUpTo) chat.readUpTo = sequence;
    if (conversationId == DemoChat.earlierFriend &&
        chat.readUpTo >= chat.messages.length) {
      _state.unread.remove(DemoParticipation.messageNotification);
    }
    _signals.add(ChatChanged(conversationId));
  }

  /// Nobody is there to see it.
  @override
  void sendTyping(String conversationId) {}

  @override
  Future<void> deleteMessage(
    String conversationId, {
    required String messageId,
  }) async {
    final messages = (await _chat(conversationId)).messages;
    final index = messages.indexWhere(
      (one) => one.id == messageId && one.isMine,
    );
    if (index < 0) throw _gone;
    messages[index] = messages[index].emptied();
    _signals
      ..add(ChatMessageDeleted(messageId))
      ..add(ChatChanged(conversationId));
  }

  @override
  Future<void> setMuted(String conversationId, {required bool muted}) async {
    (await _chat(conversationId)).isMuted = muted;
    _signals.add(ChatChanged(conversationId));
  }

  @override
  Future<void> leave(String conversationId) async {
    final chat = await _chat(conversationId);
    if (_groupOf(conversationId) != null && _canSend(conversationId, chat)) {
      throw _refuse('leave_activity_first');
    }
    chat.wasLeft = true;
    _signals.add(ChatChanged(conversationId));
  }

  @override
  Future<NowContact> connect(String userId) async {
    await Future<void>.delayed(_discovery.delay);
    if (_state.blocked.contains(userId)) throw _gone;
    if (_state.contactWith(userId).state == ContactState.none) {
      _state.ask(userId, _discovery.clock());
    }
    return DemoNowRepository.contact(_state, userId);
  }
}
