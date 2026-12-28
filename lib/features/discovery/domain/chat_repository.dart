import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';

/// Reads the person's chats and writes in them.
///
/// Failures are thrown as `AppException` with the backend's code. A chat the
/// person is not in is not found, like one that never was.
abstract interface class ChatRepository {
  /// Sends an event when something in this chat changed, and after every
  /// new connection to the server, because a change may have been missed.
  /// It never says what changed.
  Stream<void> changes(String conversationId);

  Future<Conversation> conversation(String conversationId);

  /// The newest messages without [before] and [after], the ones just before
  /// a sequence, or the ones after it. `hasMore` is about that direction.
  Future<MessagePage> messages(
    String conversationId, {
    int? before,
    int? after,
  });

  /// Sends [text]. [clientMessageId] is a random UUID made once for the
  /// message and repeated with every attempt, so it is stored once.
  Future<ChatMessage> send(
    String conversationId, {
    required String clientMessageId,
    required String text,
  });

  /// Marks everything up to [sequence] as read. The others are not told.
  Future<void> markRead(String conversationId, {required int sequence});

  /// Asks somebody to connect and says how the two stand then. When one of
  /// them asked already, that request is the answer and nothing is sent.
  Future<NowContact> connect(String userId);
}
