import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the sign-up's identifiers in the platform's secure storage: the
/// Keychain on iOS and encrypted storage on Android.
///
/// Items are readable only while the device is unlocked and are never
/// copied to backups or other devices.
final class RegistrationVault {
  RegistrationVault([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  // Versioned so a later format can ignore what an older app stored.
  static const registrationIdKey = 'registration.id.v1';
  static const tokenKey = 'registration.token.v1';
  static const tokenExpiresAtKey = 'registration.token_expires_at.v1';

  Future<void> saveRegistrationId(String id) =>
      _storage.write(key: registrationIdKey, value: id);

  Future<String?> readRegistrationId() => _storage.read(key: registrationIdKey);

  /// Stores the bearer token for the next sign-up steps with its expiry.
  Future<void> saveRegistrationToken(String token, DateTime? expiresAt) async {
    await _storage.write(key: tokenKey, value: token);
    if (expiresAt == null) {
      await _storage.delete(key: tokenExpiresAtKey);
    } else {
      await _storage.write(
        key: tokenExpiresAtKey,
        value: expiresAt.toUtc().toIso8601String(),
      );
    }
  }

  Future<String?> readRegistrationToken() => _storage.read(key: tokenKey);

  /// Forgets the registration token, for example after the server said it
  /// expired.
  Future<void> clearRegistrationToken() async {
    await _storage.delete(key: tokenKey);
    await _storage.delete(key: tokenExpiresAtKey);
  }

  /// Forgets the whole sign-up, for example when it expired.
  Future<void> clear() async {
    await _storage.delete(key: registrationIdKey);
    await _storage.delete(key: tokenKey);
    await _storage.delete(key: tokenExpiresAtKey);
  }
}
