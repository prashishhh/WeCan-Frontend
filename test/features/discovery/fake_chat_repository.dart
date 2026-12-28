import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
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
  final _signals = StreamController<void>.broadcast(sync: true);

  void signal() => _signals.add(null);

  /// Adds a message without telling the app.
  ChatMessage add(String text, {bool isMine = false, DateTime? at}) {
    final message = ChatMessage(
      id: 'm${all.length + 1}',
      sequence: all.length + 1,
      isMine: isMine,
      sentAt: at ?? now,
      text: text,
      senderName: isMine ? null : chat.person?.name,
    );
    all = [...all, message];
    return message;
  }

  @override
  Stream<void> changes(String conversationId) => _signals.stream;

  @override
  Future<Conversation> conversation(String conversationId) async {
    if (loadFailure case final failure?) throw failure;
    return chat;
  }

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
