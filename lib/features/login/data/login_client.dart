/// How the app is registered with the token server. Every value is public:
/// the app is a public client with no secret, protected by PKCE.
abstract final class LoginClient {
  static const id = 'wecan-app';

  /// The return address registered on the server. A private-use scheme, so
  /// only this app receives the code.
  static const redirectUri = 'com.wecan.app:/oauth/callback';
  static const callbackScheme = 'com.wecan.app';

  /// Reading the profile, managing devices, and a refresh token.
  static const scope = 'profile:read sessions:manage offline_access';

  /// Longest login hint accepted back from the sign-in page: an email
  /// address may be 254 characters, and anything longer is not one.
  static const maxLoginHintLength = 254;
}
