/// One line of opening hours: the days, and when it is open on them.
///
/// Days are 1 for Monday to 7 for Sunday, as in [DateTime.weekday].
final class OpeningRule {
  const OpeningRule({required this.days, required this.times});

  /// From and to; the same day twice for a single one.
  final List<(int, int)> days;

  /// Minutes after midnight. Empty when it is closed.
  final List<(int, int)> times;

  bool get isEveryDay => days.length == 1 && days.single == (1, 7);
  bool get isAllDay => times.length == 1 && times.single == (0, _day);

  static const _day = 24 * 60;
}

/// Reads the common part of OpenStreetMap's opening hours, such as
/// "Mo-Fr 09:00-17:00; Sa 10:00-14:00" or "24/7".
///
/// Returns null for anything else, such as seasons and holidays. The page
/// then shows the text as it is, which is better than a wrong time.
List<OpeningRule>? parseOpeningHours(String text) {
  final value = text.trim();
  if (value == '24/7') {
    return const [
      OpeningRule(days: [(1, 7)], times: [(0, OpeningRule._day)]),
    ];
  }
  final rules = <OpeningRule>[];
  for (final part in value.split(';')) {
    if (part.trim().isEmpty) continue;
    final rule = _rule(part.trim());
    if (rule == null) return null;
    rules.add(rule);
  }
  return rules.isEmpty ? null : rules;
}

const _names = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
final _time = RegExp(r'^(\d{1,2}):([0-5]\d)-(\d{1,2}):([0-5]\d)$');
final _splitter = RegExp(r'^(?:([A-Z][A-Za-z,\- ]*?)\s+)?(off|closed|\d.*)$');

OpeningRule? _rule(String text) {
  final match = _splitter.firstMatch(text);
  if (match == null) return null;
  final days = _days(match.group(1));
  final times = _times(match.group(2)!);
  if (days == null || times == null) return null;
  return OpeningRule(days: days, times: times);
}

List<(int, int)>? _days(String? text) {
  if (text == null) return const [(1, 7)];
  final days = <(int, int)>[];
  for (final part in text.split(',')) {
    final ends = [
      for (final name in part.trim().split('-')) _names.indexOf(name.trim()),
    ];
    if (ends.length > 2 || ends.contains(-1)) return null;
    days.add((ends.first + 1, ends.last + 1));
  }
  return days;
}

List<(int, int)>? _times(String text) {
  if (text == 'off' || text == 'closed') return const [];
  final times = <(int, int)>[];
  for (final part in text.split(',')) {
    final match = _time.firstMatch(part.trim());
    if (match == null) return null;
    int minutes(int hour) =>
        int.parse(match.group(hour)!) * 60 + int.parse(match.group(hour + 1)!);
    final (from, to) = (minutes(1), minutes(3));
    if (from >= OpeningRule._day || to > OpeningRule._day) return null;
    times.add((from, to));
  }
  return times;
}
