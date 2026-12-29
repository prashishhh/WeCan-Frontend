import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';

/// Reads the person's chats and writes in them.
///
/// Failures are thrown as `AppException` with the backend's code. A chat the
/// person is not in is not found, like one that never was.
abstract interface class ChatRepository {
  /// What happens in all chats while the app is open. Several listeners
  /// share one connection to the server.
  Stream<ChatSignal> get signals;

  /// One page of the person's chats, the last active first.
  Future<ListPage<Conversation>> conversations({String? cursor});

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

  /// Tells the others that the person is writing. There is no answer, and
  /// nothing says when it fails.
  void sendTyping(String conversationId);

  /// Deletes a message of the person for everyone, also in a closed chat.
  Future<void> deleteMessage(
    String conversationId, {
    required String messageId,
  });

  /// Turns the phone alerts of one chat off or on. Nobody else is told.
  Future<void> setMuted(String conversationId, {required bool muted});

  /// Leaves a chat of two people, which closes it for both, or the closed
  /// chat of a group. An open group is left with its activity.
  Future<void> leave(String conversationId);

  /// Asks somebody to connect and says how the two stand then. When one of
  /// them asked already, that request is the answer and nothing is sent.
  Future<NowContact> connect(String userId);
}
