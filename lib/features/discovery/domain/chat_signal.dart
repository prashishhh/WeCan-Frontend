/// What the server says while the app is open. A signal only names what to
/// read again, never a message.
sealed class ChatSignal {
  const ChatSignal();
}

/// Something in this chat changed.
final class ChatChanged extends ChatSignal {
  const ChatChanged(this.conversationId);

  final String conversationId;
}

/// This message was deleted by its sender. The signal does not name the
/// chat; [ChatChanged] follows for it.
final class ChatMessageDeleted extends ChatSignal {
  const ChatMessageDeleted(this.messageId);

  final String messageId;
}

/// Somebody else is writing. Nothing says that they stopped.
final class ChatTyping extends ChatSignal {
  const ChatTyping({
    required this.conversationId,
    required this.userId,
    required this.name,
  });

  final String conversationId;
  final String userId;
  final String name;
}

/// The app connected again, or signals were lost. Everything on the screen
/// may be out of date.
final class ChatSignalsMissed extends ChatSignal {
  const ChatSignalsMissed();
}
