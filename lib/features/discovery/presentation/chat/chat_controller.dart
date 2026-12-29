import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_list_controller.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';

/// A message that the server has not taken yet.
@immutable
final class OutgoingMessage {
  const OutgoingMessage({
    required this.clientMessageId,
    required this.text,
    this.hasFailed = false,
  });

  /// Stays the same with every attempt, so the message is stored once.
  final String clientMessageId;
  final String text;

  /// Whether the last attempt failed. It is sent again only by a tap.
  final bool hasFailed;

  OutgoingMessage copyWith({required bool hasFailed}) => OutgoingMessage(
    clientMessageId: clientMessageId,
    text: text,
    hasFailed: hasFailed,
  );
}

/// What the page of a chat shows.
@immutable
final class ChatData {
  const ChatData({
    required this.conversation,
    required this.messages,
    required this.hasOlder,
    this.outgoing = const [],
    this.isLoadingOlder = false,
    this.olderFailed = false,
  });

  final Conversation conversation;

  /// In the order they were written.
  final List<ChatMessage> messages;
  final bool hasOlder;
  final List<OutgoingMessage> outgoing;
  final bool isLoadingOlder;
  final bool olderFailed;

  ChatData copyWith({
    Conversation? conversation,
    List<ChatMessage>? messages,
    bool? hasOlder,
    List<OutgoingMessage>? outgoing,
    bool? isLoadingOlder,
    bool? olderFailed,
  }) => ChatData(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    hasOlder: hasOlder ?? this.hasOlder,
    outgoing: outgoing ?? this.outgoing,
    isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
    olderFailed: olderFailed ?? this.olderFailed,
  );
}

/// Supplies one chat by its id.
final chatControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ChatController, ChatData, String>(
      ChatController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

/// Keeps one chat up to date and sends its messages one after the other, so
/// that they arrive in the order they were written.
class ChatController extends AsyncNotifier<ChatData> {
  ChatController(this.conversationId);

  final String conversationId;

  /// The end of the line of work that must not overlap: a message that is
  /// being sent would otherwise also arrive as a new one.
  Future<void> _line = Future.value();
  int _readUpTo = 0;
  DateTime? _saidTyping;

  static const _typingPause = Duration(seconds: 3);

  ChatRepository get _repository => ref.read(chatRepositoryProvider);

  @override
  Future<ChatData> build() async {
    // Listening begins before reading, so nothing falls between the two.
    final signals = _repository.signals.listen((signal) {
      switch (signal) {
        case ChatChanged(conversationId: final id) when id == conversationId:
          catchUp();
        case ChatMessageDeleted(:final messageId):
          _empty(messageId);
        case ChatSignalsMissed():
          readAgain();
        case ChatChanged() || ChatTyping():
          break;
      }
    });
    ref.onDispose(signals.cancel);
    final loading = _repository.messages(conversationId);
    // When both fail, the first failure is the one that is shown.
    loading.ignore();
    final conversation = await _repository.conversation(conversationId);
    final page = await loading;
    _watchPhoto(conversation);
    final before = state.value;
    return ChatData(
      conversation: conversation,
      messages: page.messages,
      hasOlder: page.hasMore,
      outgoing: before?.outgoing ?? const [],
    );
  }

  /// Older messages that were loaded stay when the photo is renewed.
  void _watchPhoto(Conversation conversation) {
    if (!ref.mounted) return;
    reloadWhenPhotosExpire(
      ref,
      conversation.person?.photo?.expiresAt,
      ref.read(clockProvider)(),
      reload: () async {
        await catchUp();
        if (state.value case final data? when ref.mounted) {
          _watchPhoto(data.conversation);
        }
      },
    );
  }

  void _show(ChatData Function(ChatData data) change) {
    if (!ref.mounted) return;
    if (state.value case final data?) state = AsyncData(change(data));
  }

  Future<void> _inLine(Future<void> Function() work) =>
      _line = _line.then((_) => ref.mounted ? work() : null);

  /// Reads the chat and everything that was written after the last message
  /// on the page. What is there stays, also when this fails.
  Future<void> catchUp() => _update(_readNewer);

  /// Reads the chat and every message on the page once more, for one that
  /// was deleted while nothing said so.
  Future<void> readAgain() => _update(() async {
    final first = state.value?.messages.firstOrNull;
    await _readNewer(after: first == null ? null : first.sequence - 1);
  });

  Future<void> _update(Future<void> Function() readMessages) =>
      _inLine(() async {
        if (!state.hasValue) return;
        try {
          final conversation = await _repository.conversation(conversationId);
          _show((data) => data.copyWith(conversation: conversation));
          await readMessages();
        } on AppException catch (error, stack) {
          // The person is no longer in the chat. After any other failure the
          // next signal, or opening the chat again, brings the rest.
          if (error.failure == AppFailure.notFound && ref.mounted) {
            state = AsyncError(error, stack);
          }
        }
      });

  void _empty(String messageId) => _show(
    (data) => data.copyWith(
      messages: [
        for (final one in data.messages)
          one.id == messageId ? one.emptied() : one,
      ],
    ),
  );

  /// Reads what comes after the last message on the page, or after the
  /// sequence [after].
  Future<void> _readNewer({int? after}) async {
    var from = after;
    var hasMore = true;
    while (hasMore && ref.mounted) {
      final known = state.value?.messages ?? const [];
      final page = await _repository.messages(
        conversationId,
        after: from ?? (known.isEmpty ? 0 : known.last.sequence),
      );
      hasMore = page.hasMore && page.messages.isNotEmpty;
      if (from != null) from = page.messages.lastOrNull?.sequence;
      final last = known.isEmpty ? 0 : known.last.sequence;
      for (final one in page.messages) {
        if (!one.isMine && one.sequence > last) _stoppedTyping(one.senderId);
      }
      _show(
        (data) => data.copyWith(
          messages: mergeMessages(data.messages, page.messages),
        ),
      );
    }
  }

  /// Reads the messages before the first one on the page. After a failure
  /// only [again] tries once more.
  Future<void> loadOlder({bool again = false}) async {
    final data = state.value;
    if (data == null ||
        !data.hasOlder ||
        data.isLoadingOlder ||
        (data.olderFailed && !again)) {
      return;
    }
    _show((data) => data.copyWith(isLoadingOlder: true, olderFailed: false));
    try {
      final page = await _repository.messages(
        conversationId,
        before: data.messages.first.sequence,
      );
      _show(
        (data) => data.copyWith(
          messages: mergeMessages(data.messages, page.messages),
          hasOlder: page.hasMore,
          isLoadingOlder: false,
        ),
      );
    } on AppException {
      _show((data) => data.copyWith(isLoadingOlder: false, olderFailed: true));
    }
  }

  void _stoppedTyping(String? userId) {
    if (!ref.mounted || !ref.read(chatTypingProvider.exists)) return;
    ref.read(chatTypingProvider.notifier).stopped(conversationId, userId);
  }

  /// Tells the others that the person is writing, now and then while they
  /// do. The others show it for a little longer than the pause.
  void typing() {
    final now = ref.read(clockProvider)();
    final last = _saidTyping;
    if (last != null && now.difference(last).abs() < _typingPause) return;
    _saidTyping = now;
    _repository.sendTyping(conversationId);
  }

  /// Deletes a message of the person for everyone.
  Future<void> delete(ChatMessage message) async {
    await _repository.deleteMessage(conversationId, messageId: message.id);
    _empty(message.id);
  }

  /// Shows [text] at once and sends it. Throws when it was not taken; the
  /// message then stays on the page and can be sent again.
  Future<void> send(String text) {
    final message = OutgoingMessage(
      clientMessageId: newIdempotencyKey(),
      text: text,
    );
    _show((data) => data.copyWith(outgoing: [...data.outgoing, message]));
    // Whatever is written next is a new message.
    _saidTyping = null;
    return _send(message);
  }

  /// Sends a message that failed once more, as the same message.
  Future<void> sendAgain(OutgoingMessage message) {
    _mark(message, hasFailed: false);
    return _send(message);
  }

  /// Takes a message that was not sent off the page.
  void discard(OutgoingMessage message) => _show(
    (data) => data.copyWith(
      outgoing: [
        for (final one in data.outgoing)
          if (one.clientMessageId != message.clientMessageId) one,
      ],
    ),
  );

  Future<void> _send(OutgoingMessage message) async {
    // Leaving the page must not stop a message on its way.
    final alive = ref.keepAlive();
    AppException? failure;
    try {
      await _inLine(() async {
        try {
          await _deliver(message);
        } on AppException catch (error) {
          failure = error;
          // The same text would be refused again, so it goes back to the
          // person instead of waiting on the page.
          error.code == 'invalid_message'
              ? discard(message)
              : _mark(message, hasFailed: true);
        }
      });
    } finally {
      alive.close();
    }
    if (failure case final failure?) {
      if (failure.code == 'conversation_closed') await catchUp();
      throw failure;
    }
  }

  Future<void> _deliver(OutgoingMessage message) async {
    final sent = await _repository.send(
      conversationId,
      clientMessageId: message.clientMessageId,
      text: message.text,
    );
    if (!ref.mounted) return;
    final known = state.value?.messages ?? const <ChatMessage>[];
    final last = known.isEmpty ? 0 : known.last.sequence;
    // Somebody else wrote in between, which is read first.
    if (sent.sequence > last + 1) {
      try {
        await _readNewer();
      } on AppException {
        // The message itself arrived. The next signal brings the rest.
      }
    }
    _show(
      (data) => data.copyWith(messages: mergeMessages(data.messages, [sent])),
    );
    discard(message);
  }

  void _mark(OutgoingMessage message, {required bool hasFailed}) => _show(
    (data) => data.copyWith(
      outgoing: [
        for (final one in data.outgoing)
          one.clientMessageId == message.clientMessageId
              ? one.copyWith(hasFailed: hasFailed)
              : one,
      ],
    ),
  );

  /// Tells the server that the person has seen the newest message. A
  /// failure is not worth a message: it only counts as unread for longer.
  Future<void> markRead() async {
    final data = state.value;
    if (data == null || data.messages.isEmpty) return;
    final newest = data.messages.last;
    if (newest.sequence <= _readUpTo) return;
    final before = _readUpTo;
    _readUpTo = newest.sequence;
    // Sending marks the chat as read by itself.
    if (newest.isMine || (before == 0 && data.conversation.unread == 0)) return;
    try {
      await _repository.markRead(conversationId, sequence: newest.sequence);
      // The number on the bell counts the message as well.
      if (!ref.mounted) return;
      ref.invalidate(homeControllerProvider);
      if (ref.read(chatListProvider.exists)) {
        await ref.read(chatListProvider.notifier).readAgain(conversationId);
      }
    } on AppException {
      _readUpTo = before;
    }
  }
}
