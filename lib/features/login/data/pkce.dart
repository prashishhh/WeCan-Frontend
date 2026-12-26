import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// A PKCE pair (RFC 7636): the verifier stays in memory and the challenge,
/// its SHA-256 hash, goes with the sign-in request. Only this app instance
/// can then redeem the code that comes back.
final class Pkce {
  Pkce._(this.verifier)
    : challenge = _base64Url(sha256.convert(ascii.encode(verifier)).bytes);

  /// A new pair from 32 secure random bytes, a 43-character verifier.
  factory Pkce.generate([Random? random]) => Pkce._(randomToken(random));

  final String verifier;
  final String challenge;

  /// The only method the server accepts.
  static const method = 'S256';

  /// 32 secure random bytes, base64url-encoded without padding. Also used
  /// for the request's `state`.
  static String randomToken([Random? random]) {
    final source = random ?? Random.secure();
    return _base64Url([for (var i = 0; i < 32; i++) source.nextInt(256)]);
  }

  static String _base64Url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  @override
  String toString() => 'Pkce(<hidden>)';
}
