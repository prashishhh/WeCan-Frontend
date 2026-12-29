/// The two public names of the person, and when each may change again.
final class AccountNames {
  const AccountNames({
    required this.displayName,
    required this.username,
    this.displayNameFrom,
    this.usernameFrom,
    this.needsDisplayName = false,
    this.needsUsername = false,
  });

  /// What everyone sees. Others may have the same one.
  final String displayName;

  /// Theirs alone, without the "@".
  final String username;

  /// From when on each one may change. Null means now.
  final DateTime? displayNameFrom;
  final DateTime? usernameFrom;

  /// Whether the team took the last one away. A new one can be chosen at
  /// once then, whatever the dates say.
  final bool needsDisplayName;
  final bool needsUsername;

  bool get needsNew => needsDisplayName || needsUsername;

  static const longestDisplayName = 50;

  /// How long each one stays before it can change again.
  static const displayNameStays = Duration(days: 14);
  static const usernameStays = Duration(days: 30);

  bool canChangeDisplayName(DateTime now) =>
      needsDisplayName || _isPast(displayNameFrom, now);

  bool canChangeUsername(DateTime now) =>
      needsUsername || _isPast(usernameFrom, now);

  static bool _isPast(DateTime? from, DateTime now) =>
      from == null || !from.isAfter(now);

  @override
  String toString() => 'AccountNames(…)';
}
