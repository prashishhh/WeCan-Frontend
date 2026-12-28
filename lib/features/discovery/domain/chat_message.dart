/// One message of a chat.
final class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sequence,
    required this.isMine,
    required this.sentAt,
    this.text,
    this.senderName,
  });

  final String id;

  /// Its place in the chat, counted up without gaps between two people.
  final int sequence;
  final bool isMine;
  final DateTime sentAt;

  /// Null once the account of its sender was deleted.
  final String? text;
  final String? senderName;

  /// The most characters the backend takes.
  static const longestText = 2000;
}

/// Some messages of a chat, in the order they were written.
typedef MessagePage = ({List<ChatMessage> messages, bool hasMore});

/// Puts [more] into [known], in order. The same message can arrive twice,
/// for example as the answer to sending it and with the next signal.
List<ChatMessage> mergeMessages(
  List<ChatMessage> known,
  List<ChatMessage> more,
) {
  final bySequence = {
    for (final message in known) message.sequence: message,
    for (final message in more) message.sequence: message,
  };
  return bySequence.values.toList()
    ..sort((a, b) => a.sequence.compareTo(b.sequence));
}
