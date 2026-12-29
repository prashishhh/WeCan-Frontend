import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';

/// Keeps one chat that a test fills, and writes down each change.
final class FakeChatRepository implements ChatRepository {
  FakeChatRepository(this.chat, {required this.now});

  Conversation chat;

  /// When a message that is sent gets its time.
  final DateTime now;

  /// Everything the server has, in order.
  List<ChatMessage> all = [];
  int pageSize = 30;
  AppException? loadFailure;
  AppException? olderFailure;
  AppException? sendFailure;
  AppException? connectFailure;
  NowContact answer = (state: ContactState.requestSent, requestId: 'r1');

  /// Holds the answer to a message back until it completes.
  Completer<void>? sending;

  final log = <String>[];

  /// The id of the app for every attempt to send.
  final attempts = <String>[];

  /// What was sent, by the id of the app.
  final _stored = <String, ChatMessage>{};
  final _signals = StreamController<ChatSignal>.broadcast(sync: true);

  /// The list of all chats, when a test is about more than [chat].
  List<Conversation>? list;
  String? nextCursor;
  AppException? changeFailure;

  /// Says that something changed in the chat [id].
  void signal([String id = 'c1']) => _signals.add(ChatChanged(id));

  void tell(ChatSignal signal) => _signals.add(signal);

  /// Adds a message without telling the app.
  ChatMessage add(String text, {bool isMine = false, DateTime? at}) {
    final message = ChatMessage(
      id: 'm${all.length + 1}',
      sequence: all.length + 1,
      isMine: isMine,
      sentAt: at ?? now,
      text: text,
      senderId: isMine ? 'me' : chat.person?.userId,
      senderName: isMine ? null : chat.person?.name,
    );
    all = [...all, message];
    return message;
  }

  @override
  Stream<ChatSignal> get signals => _signals.stream;

  @override
  Future<ListPage<Conversation>> conversations({String? cursor}) async {
    log.add('list ${cursor ?? 'first'}');
    if (loadFailure case final failure?) throw failure;
    return ListPage(
      cursor == null ? list ?? [chat] : const [],
      nextCursor: cursor == null ? nextCursor : null,
    );
  }

  @override
  Future<Conversation> conversation(String conversationId) async {
    if (loadFailure case final failure?) throw failure;
    final list = this.list;
    if (list == null) return chat;
    return list.firstWhere(
      (one) => one.id == conversationId,
      orElse: () =>
          throw const AppException(AppFailure.notFound, statusCode: 404),
    );
  }

  Future<void> _change(String change) async {
    log.add(change);
    if (changeFailure case final failure?) throw failure;
  }

  @override
  void sendTyping(String conversationId) => log.add('typing');

  @override
  Future<void> deleteMessage(
    String conversationId, {
    required String messageId,
  }) => _change('delete $messageId');

  @override
  Future<void> setMuted(String conversationId, {required bool muted}) =>
      _change('${muted ? 'mute' : 'unmute'} $conversationId');

  @override
  Future<void> leave(String conversationId) => _change('leave $conversationId');

  @override
  Future<MessagePage> messages(
    String conversationId, {
    int? before,
    int? after,
  }) async {
    if (loadFailure case final failure?) throw failure;
    if (after != null) {
      log.add('after $after');
      final newer = all.where((one) => one.sequence > after).toList();
      return (
        messages: newer.take(pageSize).toList(),
        hasMore: newer.length > pageSize,
      );
    }
    if (before != null) {
      log.add('before $before');
      if (olderFailure case final failure?) throw failure;
    }
    final older = all
        .where((one) => before == null || one.sequence < before)
        .toList();
    final skipped = older.length > pageSize ? older.length - pageSize : 0;
    return (messages: older.sublist(skipped), hasMore: skipped > 0);
  }

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String clientMessageId,
    required String text,
  }) async {
    attempts.add(clientMessageId);
    log.add('send $text');
    await sending?.future;
    if (sendFailure case final failure?) throw failure;
    return _stored[clientMessageId] ??= add(text, isMine: true);
  }

  @override
  Future<void> markRead(String conversationId, {required int sequence}) async =>
      log.add('read $sequence');

  @override
  Future<NowContact> connect(String userId) async {
    log.add('connect $userId');
    if (connectFailure case final failure?) throw failure;
    return answer;
  }
}
