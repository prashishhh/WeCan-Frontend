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
final class NowSession {
  const NowSession({
    required this.status,
    required this.endsAt,
    this.category,
    this.waitingInvitations = 0,
    this.matchedName,
    this.matchedPhoto,
  });

  /// A session lasts at most this long, so it is one full turn of the ring.
  static const longest = Duration(hours: 2);

  final NowStatus status;
  final DateTime endsAt;

  /// What they feel like doing, in words, when they said so.
  final String? category;
  final int waitingInvitations;

  /// Who they are meeting, while [status] is [NowStatus.matched].
  final String? matchedName;
  final String? matchedPhoto;

  bool isOpenAt(DateTime now) => endsAt.isAfter(now);

  Duration leftAt(DateTime now) =>
      isOpenAt(now) ? endsAt.difference(now) : Duration.zero;

  /// How much of a full ring is left, from 0 to 1.
  double ringAt(DateTime now) =>
      (leftAt(now).inSeconds / longest.inSeconds).clamp(0.0, 1.0);
}
