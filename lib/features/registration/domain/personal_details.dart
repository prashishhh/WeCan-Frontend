/// The private details of a sign-up, plus the display name the person
/// chooses to show.
final class PersonalDetails {
  const PersonalDetails({
    required this.fullName,
    required this.displayName,
    required this.dateOfBirth,
  });

  /// Kept private. 1–[fullNameMaxLength] visible characters.
  final String fullName;

  /// Shown to other people. 1–[displayNameMaxLength] visible characters.
  final String displayName;

  /// The calendar date only; the time of day is ignored.
  final DateTime dateOfBirth;

  static const fullNameMaxLength = 150;
  static const displayNameMaxLength = 50;

  /// The youngest age that may sign up.
  static const minimumAge = 18;

  /// The date of birth as the API expects it, `YYYY-MM-DD`.
  String get dateOfBirthIso {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${dateOfBirth.year.toString().padLeft(4, '0')}-'
        '${two(dateOfBirth.month)}-${two(dateOfBirth.day)}';
  }

  /// Whether someone born on [birthDate] is at least [minimumAge] on
  /// [today], by calendar date as the server counts it: a 29 February
  /// birthday turns 18 on 1 March in a year without one.
  static bool isOldEnough(DateTime birthDate, DateTime today) {
    final year = today.year - minimumAge;
    // Subtracts years from today, as the server does, so 29 February
    // becomes 28 February in a year without it.
    final lastDay = DateTime.utc(year, today.month + 1, 0).day;
    final cutoff = DateTime.utc(year, today.month, today.day.clamp(1, lastDay));
    final birth = DateTime.utc(birthDate.year, birthDate.month, birthDate.day);
    return !birth.isAfter(cutoff);
  }

  /// Hides the private details if this object is ever printed.
  @override
  String toString() => 'PersonalDetails(…)';
}
