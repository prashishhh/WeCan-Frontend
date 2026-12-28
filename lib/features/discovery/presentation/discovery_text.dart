import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// Turns dates, times and categories into words, the same way on every
/// screen. All times are Nepal's.
final class DiscoveryText {
  DiscoveryText(this._context, {required this.today})
    : strings = AppLocalizations.of(_context);

  final BuildContext _context;

  /// The current day in Nepal, from `todayProvider`.
  final DateTime today;
  final AppLocalizations strings;

  String get _locale => Localizations.localeOf(_context).toString();

  /// "Sunday, 27 December".
  String fullDate() => DateFormat('EEEE, d MMMM', _locale).format(today);

  /// "10 January".
  String date(DateTime moment) =>
      DateFormat('d MMMM', _locale).format(NepalTime.of(moment));

  /// "27", for the large number on a card.
  String dayNumber(DateTime moment) =>
      DateFormat('d', _locale).format(NepalTime.of(moment));

  /// "Today", "Tomorrow", "Wednesday" within a week, or "10 January".
  String day(DateTime moment) {
    final days = NepalTime.dayOf(moment).difference(today).inDays;
    return switch (days) {
      0 => strings.dayToday,
      1 => strings.dayTomorrow,
      > 1 && < 7 => DateFormat.EEEE(_locale).format(NepalTime.of(moment)),
      _ => date(moment),
    };
  }

  /// "5:30 AM", or "05:30" when the phone uses a 24-hour clock.
  String time(DateTime moment) =>
      MaterialLocalizations.of(_context).formatTimeOfDay(
        TimeOfDay.fromDateTime(NepalTime.of(moment)),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(_context),
      );

  /// "Today, 4:00 PM".
  String dayAndTime(DateTime moment) =>
      strings.dayAndTime(day(moment), time(moment));

  /// "Tomorrow at 5:30 AM".
  String dayAtTime(DateTime moment) =>
      strings.dayAtTime(day(moment), time(moment));

  /// "1 hr 35 min left". Part of a minute counts as a whole one.
  String timeLeft(Duration left) {
    final minutes = (left.inSeconds / Duration.secondsPerMinute).ceil();
    final hours = minutes ~/ Duration.minutesPerHour;
    final rest = minutes % Duration.minutesPerHour;
    if (hours == 0) return strings.timeLeftMinutes(minutes);
    return rest == 0
        ? strings.timeLeftWholeHours(hours)
        : strings.timeLeftHours(hours, rest);
  }

  /// One place is "Café", while the backend names the whole group "Cafés".
  /// A category the app does not know keeps the backend's name.
  String placeCategory(Choice category) => strings.placeCategory(
    // Message choices cannot contain a dash.
    category.code.replaceAll('-', ''),
    category.name,
  );
}
