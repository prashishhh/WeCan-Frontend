/// A device that is signed in to the account.
final class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.device,
    required this.signedInAt,
    required this.lastUsedAt,
    required this.isCurrent,
  });

  final String id;

  /// What kind of device it is, such as "iPhone" or "Android device".
  final String device;
  final DateTime signedInAt;
  final DateTime lastUsedAt;

  /// Whether it is the one in the person's hand.
  final bool isCurrent;
}
