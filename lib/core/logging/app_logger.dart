import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/config/app_config.dart';

/// Supplies the app's logger, enabled only when the configuration allows.
final appLoggerProvider = Provider<AppLogger>((ref) {
  return AppLogger(enabled: ref.watch(appConfigProvider).loggingEnabled);
});

/// Accept only static event names and safe metadata, never raw exceptions.
class AppLogger {
  const AppLogger({required this.enabled});
  final bool enabled;

  void event(String name, {int? statusCode}) {
    if (kDebugMode && enabled) {
      developer.log('$name status=$statusCode', name: 'we_can');
    }
  }

  void reportUnhandled(String source, Object error, StackTrace? stackTrace) {
    developer.log(
      '$source type=${error.runtimeType}',
      name: 'we_can',
      level: 1000,
      stackTrace: kDebugMode ? stackTrace : null,
    );
  }
}
