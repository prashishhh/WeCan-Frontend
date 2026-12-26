/// Tokens from `/connect/token`. The access token lasts 15 minutes; the
/// refresh token rotates on every use.
final class TokenSet {
  const TokenSet({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  /// Whether the access token should be renewed before use, allowing a
  /// minute for clock drift and the request itself.
  bool isStale(DateTime now) =>
      !now.isBefore(expiresAt.subtract(const Duration(minutes: 1)));

  // Tokens must never reach logs or error reports.
  @override
  String toString() => 'TokenSet(<hidden>)';
}
