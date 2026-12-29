import 'package:we_can/features/discovery/domain/chat_message.dart';

/// One chat of the demo with an invented person or group.
final class DemoChat {
  DemoChat({this.openedAt});

  /// Somebody met before the demo began. That chat is closed by now.
  static const earlierFriend = 'bikash';

  /// Orders the chat while nobody wrote anything.
  final DateTime? openedAt;

  /// When the meeting it was opened for ends.
  DateTime? meetingEndsAt;

  /// Whether an accepted application opened it. It then stays open.
  bool isFromApplication = false;

  final messages = <ChatMessage>[];

  /// The answer to each message that was sent, by the app's own id for it.
  final sent = <String, ChatMessage>{};

  /// How far the person has read.
  int readUpTo = 0;
  bool isMuted = false;

  /// Whether the person left it. Being in contact again brings it back.
  bool wasLeft = false;
}
