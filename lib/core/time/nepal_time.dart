/// The time in Nepal, which every plan in the app is shown in.
///
/// The backend sends moments in UTC. Nepal is always 5 hours 45 minutes
/// ahead and has no summer time, so no time zone database is needed.
abstract final class NepalTime {
  static const _offset = Duration(hours: 5, minutes: 45);

  /// The date and time on a clock in Nepal at [moment], for reading its
  /// day, hour and minute. It is not a moment to compare with others.
  static DateTime of(DateTime moment) => moment.toUtc().add(_offset);

  /// The calendar day in Nepal at [moment].
  static DateTime dayOf(DateTime moment) {
    final local = of(moment);
    return DateTime.utc(local.year, local.month, local.day);
  }

  /// The moment when a clock in Nepal shows this date and time.
  static DateTime at(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
  ]) => DateTime.utc(year, month, day, hour, minute).subtract(_offset);
}
