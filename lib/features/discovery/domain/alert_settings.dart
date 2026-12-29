/// What an alert on the phone can be about. The names are the backend's.
enum AlertGroup { messages, requests, invitations, answers, changes, reminders }

/// Which alerts the person wants on their phones. The list inside the app
/// always shows everything.
final class AlertSettings {
  const AlertSettings(this.wanted);

  /// Everything is on until the person changes it.
  static final all = AlertSettings(AlertGroup.values.toSet());

  final Set<AlertGroup> wanted;

  bool wants(AlertGroup group) => wanted.contains(group);

  /// The same with [group] switched the other way.
  AlertSettings toggled(AlertGroup group) => AlertSettings(
    wants(group) ? wanted.difference({group}) : {...wanted, group},
  );
}
