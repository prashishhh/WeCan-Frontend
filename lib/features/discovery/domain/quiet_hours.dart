/// A time on the clock on the wall, without a day.
typedef WallTime = ({int hour, int minute});

/// When the person's phones stay silent. An [until] before [from] is on the
/// next day.
final class QuietHours {
  const QuietHours({
    required this.isOn,
    required this.from,
    required this.until,
    required this.timeZone,
  });

  /// What the backend suggests until the person chooses.
  static const suggested = QuietHours(
    isOn: false,
    from: (hour: 22, minute: 0),
    until: (hour: 7, minute: 0),
    timeZone: 'Asia/Kathmandu',
  );

  final bool isOn;
  final WallTime from;
  final WallTime until;

  /// Where the clock hangs, such as "Asia/Kathmandu".
  final String timeZone;

  /// Whether they last any time at all. The backend refuses two equal
  /// times.
  bool get isValid => from != until;

  QuietHours copyWith({bool? isOn, WallTime? from, WallTime? until}) =>
      QuietHours(
        isOn: isOn ?? this.isOn,
        from: from ?? this.from,
        until: until ?? this.until,
        timeZone: timeZone,
      );
}
