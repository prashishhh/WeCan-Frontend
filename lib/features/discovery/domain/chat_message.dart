/// One message of a chat.
final class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sequence,
    required this.isMine,
    required this.sentAt,
    this.text,
    this.senderId,
    this.senderName,
  });

  final String id;

  /// Its place in the chat, counted up without gaps between two people.
  final int sequence;
  final bool isMine;
  final DateTime sentAt;

  /// Null once it was deleted: by its sender, by the team, or with the
  /// account of its sender. The words never come back.
  final String? text;

  /// Null, like [senderName], once their account was deleted.
  final String? senderId;
  final String? senderName;

  bool get isDeleted => text == null;

  /// The same place in the chat, without the words.
  ChatMessage emptied() => ChatMessage(
    id: id,
    sequence: sequence,
    isMine: isMine,
    sentAt: sentAt,
    senderId: senderId,
    senderName: senderName,
  );

  /// The most characters the backend takes.
  static const longestText = 2000;
}

/// Some messages of a chat, in the order they were written.
typedef MessagePage = ({List<ChatMessage> messages, bool hasMore});

/// Puts [more] into [known], in order. The same message can arrive twice,
/// for example as the answer to sending it and with the next signal. One
/// that is deleted stays so, also when an older answer still has its words.
List<ChatMessage> mergeMessages(
  List<ChatMessage> known,
  List<ChatMessage> more,
) {
  final bySequence = {for (final message in known) message.sequence: message};
  for (final message in more) {
    if (bySequence[message.sequence]?.isDeleted ?? false) continue;
    bySequence[message.sequence] = message;
  }
  return bySequence.values.toList()
    ..sort((a, b) => a.sequence.compareTo(b.sequence));
}
