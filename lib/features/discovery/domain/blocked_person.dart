/// Somebody the person blocked. The backend sends no photo of them.
final class BlockedPerson {
  const BlockedPerson({
    required this.userId,
    required this.displayName,
    required this.username,
    required this.blockedAt,
  });

  final String userId;
  final String displayName;

  /// Without the "@".
  final String username;
  final DateTime blockedAt;

  // Keeps the name out of logs and error reports.
  @override
  String toString() => 'BlockedPerson(<hidden>)';
}
