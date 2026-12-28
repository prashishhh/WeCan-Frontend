import 'package:we_can/features/discovery/domain/now_time.dart';

/// Where a person's own WE CAN NOW session stands.
enum NowStatus {
  /// Others can see it and ask to meet.
  active,

  /// Hidden by its owner. The end time does not move.
  paused,

  /// An invitation was accepted and the two have a chat.
  matched,
}

/// The person's own open session. It ends by itself at [endsAt].
final class NowSession with NowTime {
  const NowSession({
    required this.id,
    required this.status,
    required this.endsAt,
    this.category,
    this.waitingInvitations = 0,
    this.matchedName,
    this.matchedPhoto,
  });

  final String id;
  final NowStatus status;

  @override
  final DateTime endsAt;

  /// What they feel like doing, in words, when they said so.
  final String? category;
  final int waitingInvitations;

  /// Who they are meeting, while [status] is [NowStatus.matched].
  final String? matchedName;
  final String? matchedPhoto;
}
