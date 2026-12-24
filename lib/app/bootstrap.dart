import 'dart:ui';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/logging/app_logger.dart';

void bootstrap(AppConfig config) {
  final logger = AppLogger(enabled: config.loggingEnabled);
  FlutterError.onError = (details) {
    logger.reportUnhandled(
      'flutter.unhandled',
      details.exception,
      details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.reportUnhandled('dart.unhandled', error, stackTrace);
    // Acknowledge only after recording the failure once.
    return true;
  };
  runApp(
    DevicePreview(
      enabled: kDebugMode,
      builder: (context) => ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          appLoggerProvider.overrideWithValue(logger),
        ],
        child: const WeCanApp(),
      ),
    ),
  );
}
