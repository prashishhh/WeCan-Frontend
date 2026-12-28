import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// Turns a WE CAN NOW session into words, the same way on every page.
extension NowWords on NowDetails {
  /// What the person wrote. Without a note it is made from what they chose,
  /// so every row still says what they are up for.
  String headline(AppLocalizations strings) {
    if (note.isNotEmpty) return note;
    if (category case final category?) {
      return strings.nowUpFor(category.name.toLowerCase());
    }
    return strings.nowUpForIntent(intents.firstOrNull?.name ?? 'none');
  }

  /// "Food, Friendship, Socializing".
  String about(AppLocalizations strings) => [
    if (category case final category?) category.name,
    for (final intent in intents) strings.nowIntent(intent.name),
  ].join(', ');
}

/// One of the lengths a session can have in words, such as "1½ hours".
String nowLengthText(int minutes, AppLocalizations strings) =>
    strings.nowLength(switch (minutes) {
      30 => 'half',
      60 => 'one',
      90 => 'oneAndHalf',
      _ => 'two',
    });

/// "50 min" or "1 hr 20 min", for under a face. Part of a minute counts as
/// a whole one, as in `DiscoveryText.timeLeft`.
String nowShortLeft(Duration left, AppLocalizations strings) {
  final (hours, minutes) = nowClock(left);
  if (hours == 0) return strings.nowShortMinutes(minutes);
  return minutes == 0
      ? strings.nowShortHours(hours)
      : strings.nowShortHoursMinutes(hours, minutes);
}

/// The hours and minutes that are left, rounded up to a whole minute.
(int, int) nowClock(Duration left) {
  final minutes = (left.inSeconds / Duration.secondsPerMinute).ceil();
  return (
    minutes ~/ Duration.minutesPerHour,
    minutes % Duration.minutesPerHour,
  );
}

/// "Food, until 5:15 PM": what a meeting is for and when its time ends.
String nowForWhat(NowDetails details, DiscoveryText text) {
  final strings = text.strings;
  final intent = details.intents.firstOrNull;
  final what =
      details.category?.name ??
      (intent == null ? null : strings.nowIntent(intent.name));
  return [?what, strings.nowUntilShort(text.time(details.endsAt))].join(', ');
}
