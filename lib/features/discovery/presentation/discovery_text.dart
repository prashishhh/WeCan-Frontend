import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opening_hours.dart';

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

  /// "10 January".
  String date(DateTime moment) =>
      DateFormat('d MMMM', _locale).format(NepalTime.of(moment));

  /// "27", for the large number on a card.
  String dayNumber(DateTime moment) =>
      DateFormat('d', _locale).format(NepalTime.of(moment));

  /// "Sun", above the large day of a plan.
  String shortWeekday(DateTime moment) =>
      DateFormat.E(_locale).format(NepalTime.of(moment));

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

  /// "Today", "Tomorrow", "Friday" within a week, or "Sat 16 Jan", for the
  /// large day of a plan.
  String bigDay(DateTime moment) {
    final days = NepalTime.dayOf(moment).difference(today).inDays;
    return days >= 0 && days < 7
        ? dayName(moment)
        : DateFormat('E d MMM', _locale).format(NepalTime.of(moment));
  }

  /// When something that began at [from] ends: "8:00 PM", with the day when
  /// that is another one.
  String until(DateTime from, DateTime to) =>
      NepalTime.dayOf(from) == NepalTime.dayOf(to) ? time(to) : dayAndTime(to);

  /// "Today", "Tomorrow" or "Wednesday", for beside the date.
  String dayName(DateTime moment) =>
      switch (NepalTime.dayOf(moment).difference(today).inDays) {
        0 => strings.dayToday,
        1 => strings.dayTomorrow,
        _ => DateFormat.EEEE(_locale).format(NepalTime.of(moment)),
      };

  /// "10 minutes ago" or "2 hours ago" today, "6:20 PM" yesterday, and
  /// "24 December" before that.
  String ago(DateTime moment, {required DateTime now}) {
    switch (NepalTime.dayOf(moment).difference(today).inDays) {
      case >= 0:
        final past = now.difference(moment);
        if (past.inMinutes < 1) return strings.agoNow;
        if (past.inHours < 1) return strings.agoMinutes(past.inMinutes);
        return strings.agoHours(past.inHours);
      case -1:
        return time(moment);
      default:
        return date(moment);
    }
  }

  /// "10 minutes ago", "Yesterday" or "24 December", where no title above
  /// names the day.
  String since(DateTime moment, {required DateTime now}) =>
      _daysAgo(moment) == 1 ? strings.dayYesterday : ago(moment, now: now);

  /// "Today", "Yesterday" or "24 December".
  String pastDay(DateTime moment) => switch (_daysAgo(moment)) {
    <= 0 => strings.dayToday,
    1 => strings.dayYesterday,
    _ => date(moment),
  };

  int _daysAgo(DateTime moment) =>
      today.difference(NepalTime.dayOf(moment)).inDays;

  /// "5:30 AM", or "05:30" when the phone uses a 24-hour clock.
  String time(DateTime moment) =>
      _clock(TimeOfDay.fromDateTime(NepalTime.of(moment)));

  String _clock(TimeOfDay time) => MaterialLocalizations.of(_context)
      .formatTimeOfDay(
        time,
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(_context),
      );

  /// Opening hours in words, one line for each rule. Hours the app cannot
  /// read stay as they are.
  String openingHours(String hours) {
    final rules = parseOpeningHours(hours);
    if (rules == null) return hours;
    return rules.map(_openingRule).join('\n');
  }

  String _openingRule(OpeningRule rule) {
    // The first of January 2024 was a Monday.
    String weekday(int day) =>
        DateFormat.EEEE(_locale).format(DateTime.utc(2024, 1, day));
    String clock(int minutes) => _clock(
      TimeOfDay(
        hour: minutes ~/ TimeOfDay.minutesPerHour % TimeOfDay.hoursPerDay,
        minute: minutes % TimeOfDay.minutesPerHour,
      ),
    );
    final days = rule.isEveryDay
        ? strings.hoursEveryDay
        : [
            for (final (from, to) in rule.days)
              from == to
                  ? weekday(from)
                  : strings.hoursRange(weekday(from), weekday(to)),
          ].join(', ');
    final times = rule.isAllDay
        ? strings.hoursAllDay
        : rule.times.isEmpty
        ? strings.hoursClosed
        : [
            for (final (from, to) in rule.times)
              strings.hoursRange(clock(from), clock(to)),
          ].join(', ');
    return strings.hoursLine(days, times);
  }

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
