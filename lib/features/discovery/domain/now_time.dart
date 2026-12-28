/// Time that runs out. Shared by the person's own session and everybody
/// else's, so each ring in the app empties in the same way.
mixin NowTime {
  /// A session lasts at most this long, so it is one full turn of the ring.
  static const longest = Duration(hours: 2);

  DateTime get endsAt;

  bool isOpenAt(DateTime now) => endsAt.isAfter(now);

  Duration leftAt(DateTime now) =>
      isOpenAt(now) ? endsAt.difference(now) : Duration.zero;

  /// How much of a full ring is left, from 0 to 1.
  double ringAt(DateTime now) =>
      (leftAt(now).inSeconds / longest.inSeconds).clamp(0.0, 1.0);
}
