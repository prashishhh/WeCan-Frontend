import 'package:we_can/features/discovery/domain/chat_message.dart';

/// One chat of the demo with an invented person.
final class DemoChat {
  /// Somebody met before the demo began. That chat is closed by now.
  static const earlierFriend = 'bikash';

  /// When the meeting it was opened for ends.
  DateTime? meetingEndsAt;

  final messages = <ChatMessage>[];

  /// The answer to each message that was sent, by the app's own id for it.
  final sent = <String, ChatMessage>{};

  /// How far the person has read.
  int readUpTo = 0;
}
