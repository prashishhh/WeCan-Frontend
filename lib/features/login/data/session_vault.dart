import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the refresh token in the platform's secure storage: the Keychain
/// on iOS and encrypted storage on Android.
///
/// The item is readable only while the device is unlocked and is never
/// copied to backups or other devices. Access tokens live in memory only.
final class SessionVault {
  SessionVault([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  // Versioned so a later format can ignore what an older app stored.
  static const refreshTokenKey = 'login.refresh_token.v1';

  Future<String?> readRefreshToken() => _storage.read(key: refreshTokenKey);

  Future<void> saveRefreshToken(String token) =>
      _storage.write(key: refreshTokenKey, value: token);

  Future<void> clear() => _storage.delete(key: refreshTokenKey);
}
