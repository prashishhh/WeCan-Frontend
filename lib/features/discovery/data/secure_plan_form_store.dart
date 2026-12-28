import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:we_can/features/discovery/data/plan_form_codec.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_form_store.dart';

/// Keeps a half-finished plan in the phone's secure storage, because it can
/// say where the person will be. It is never copied to backups or other
/// devices, and nothing about it is logged.
final class SecurePlanFormStore implements PlanFormStore {
  SecurePlanFormStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  // Versioned so a later format can ignore what an older app stored.
  static const key = 'discovery.plan_form.v1';

  @override
  Future<PlanForm?> read() async {
    try {
      final text = await _storage.read(key: key);
      if (text == null) return null;
      return PlanFormCodec.decode(jsonDecode(text) as Map<String, Object?>);
    } on PlatformException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> save(PlanForm form) => _quietly(
    () =>
        _storage.write(key: key, value: jsonEncode(PlanFormCodec.encode(form))),
  );

  @override
  Future<void> clear() => _quietly(() => _storage.delete(key: key));

  static Future<void> _quietly(Future<void> Function() change) async {
    try {
      await change();
    } on PlatformException {
      // The form still lives on its page.
    }
  }
}
