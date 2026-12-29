import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Somebody who is writing right now.
typedef Typist = ({String userId, String name});

/// Supplies who is writing, by the id of the chat.
final chatTypingProvider =
    NotifierProvider.autoDispose<ChatTypists, Map<String, List<Typist>>>(
      ChatTypists.new,
    );

/// Nothing says that somebody stopped writing, so they are taken off a few
/// seconds after the last signal, or when their message arrives.
class ChatTypists extends Notifier<Map<String, List<Typist>>> {
  static const _shownFor = Duration(seconds: 5);

  final _ends = <(String, String), Timer>{};

  @override
  Map<String, List<Typist>> build() {
    final signals = ref.watch(chatRepositoryProvider).signals.listen((signal) {
      if (signal is ChatTyping) _show(signal);
    });
    ref.onDispose(() {
      signals.cancel();
      for (final end in _ends.values) {
        end.cancel();
      }
      _ends.clear();
    });
    return const {};
  }

  void _show(ChatTyping typing) {
    final ChatTyping(:conversationId, :userId, :name) = typing;
    _ends.remove((conversationId, userId))?.cancel();
    _ends[(conversationId, userId)] = Timer(
      _shownFor,
      () => stopped(conversationId, userId),
    );
    final before = state[conversationId] ?? const [];
    if (before.any((one) => one.userId == userId)) return;
    state = {
      ...state,
      conversationId: [...before, (userId: userId, name: name)],
    };
  }

  /// Takes [userId] off at once, because their message is there.
  void stopped(String conversationId, String? userId) {
    _ends.remove((conversationId, userId))?.cancel();
    final before = state[conversationId];
    if (before == null || !before.any((one) => one.userId == userId)) return;
    state = {
      ...state,
      conversationId: [
        for (final one in before)
          if (one.userId != userId) one,
      ],
    };
  }
}

/// "Riya is typing", or null when nobody is.
String? typingWords(List<Typist> typists, AppLocalizations strings) =>
    switch (typists) {
      [] => null,
      [final one] => strings.chatTypingOne(one.name),
      [final one, final two] => strings.chatTypingTwo(one.name, two.name),
      _ => strings.chatTypingMany,
    };
