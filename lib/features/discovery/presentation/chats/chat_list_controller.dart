import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the person's chats, the last active first.
final chatListProvider =
    AsyncNotifierProvider.autoDispose<
      ChatListController,
      PagedItems<Conversation>
    >(ChatListController.new, retry: (_, _) => null);

/// Keeps the list up to date while the app is open. A chat that changed is
/// read by itself, so the person keeps their place.
class ChatListController extends PagedController<Conversation> {
  /// Changes are read one after the other, so an older answer never comes
  /// after a newer one.
  Future<void> _line = Future.value();

  ChatRepository get _repository => ref.read(chatRepositoryProvider);

  @override
  Future<PagedItems<Conversation>> build() async {
    final missed = <String>{};
    // Listening begins before reading, so nothing falls between the two.
    final signals = _repository.signals.listen((signal) {
      switch (signal) {
        case ChatChanged(:final conversationId):
          state.isLoading
              ? missed.add(conversationId)
              : readAgain(conversationId);
        case ChatSignalsMissed():
          refresh();
        case ChatMessageDeleted() || ChatTyping():
          break;
      }
    });
    ref.onDispose(signals.cancel);
    final list = await super.build();
    if (missed.isNotEmpty) {
      // Once the list itself is there.
      Future.microtask(() => missed.forEach(readAgain)).ignore();
    }
    return list;
  }

  @override
  Future<ListPage<Conversation>> load(String? cursor) =>
      _repository.conversations(cursor: cursor);

  @override
  PhotoLinks? photoOf(Conversation item) => item.person?.photo;

  @override
  String idOf(Conversation item) => item.id;

  /// Reads one chat and puts it where it belongs now.
  Future<void> readAgain(String conversationId) =>
      _line = _line.then((_) async {
        if (!ref.mounted || !state.hasValue) return;
        Conversation? chat;
        try {
          chat = await _repository.conversation(conversationId);
        } on AppException catch (error) {
          // The next signal, or pulling down, brings the rest.
          if (error.failure != AppFailure.notFound) return;
        }
        if (!ref.mounted) return;
        chat == null ? drop(conversationId) : _put(chat);
      });

  void _put(Conversation chat) {
    final last = chat.lastMessage;
    if (last != null && !last.isMine && ref.read(chatTypingProvider.exists)) {
      final known = state.value?.items.where((one) => one.id == chat.id);
      final before = known?.firstOrNull?.lastMessage?.sequence ?? 0;
      if (last.sequence > before) {
        ref.read(chatTypingProvider.notifier).stopped(chat.id, last.senderId);
      }
    }
    final hasMore = state.value?.nextCursor != null;
    change((items) {
      final others = [
        for (final one in items)
          if (one.id != chat.id) one,
      ];
      final place = others.indexWhere(
        (one) => one.lastActivityAt.isBefore(chat.lastActivityAt),
      );
      if (place >= 0) return others..insert(place, chat);
      // Further down than what is loaded. Its page brings it.
      final isKnown = others.length < items.length;
      return hasMore && !isKnown ? others : (others..add(chat));
    });
  }

  /// Takes a chat off the list.
  void drop(String conversationId) => change(
    (items) => [
      for (final one in items)
        if (one.id != conversationId) one,
    ],
  );
}
