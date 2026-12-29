import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps one half-finished form in the phone's secure storage, because it
/// can say where the person will be. It is never copied to backups or other
/// devices, and nothing about it is logged.
///
/// Failures are swallowed: the form then still lives on its page. What an app
/// of another version wrote counts as nothing.
final class SecureForm<T> {
  const SecureForm({
    required this.key,
    required this.encode,
    required this.decode,
    FlutterSecureStorage? storage,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
           );

  final FlutterSecureStorage _storage;

  /// Versioned, so that a later format can ignore what an older app stored.
  final String key;
  final Map<String, Object?> Function(T form) encode;

  /// Throws a [FormatException] or [TypeError] on values it cannot read.
  final T Function(Map<String, Object?> values) decode;

  Future<T?> read() async {
    try {
      final text = await _storage.read(key: key);
      if (text == null) return null;
      return decode(jsonDecode(text) as Map<String, Object?>);
    } on PlatformException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> save(T form) =>
      _quietly(() => _storage.write(key: key, value: jsonEncode(encode(form))));

  Future<void> clear() => _quietly(() => _storage.delete(key: key));

  static Future<void> _quietly(Future<void> Function() change) async {
    try {
      await change();
    } on PlatformException {
      // The form still lives on its page.
    }
  }
}
