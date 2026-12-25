import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/logging/app_logger.dart';
import 'package:we_can/features/welcome/data/preferences_welcome_repository.dart';
import 'package:we_can/features/welcome/presentation/welcome_providers.dart';

void bootstrap(AppConfig config) {
  _registerFontLicences();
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
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appLoggerProvider.overrideWithValue(logger),
        welcomeRepositoryProvider.overrideWithValue(
          PreferencesWelcomeRepository(SharedPreferencesAsync()),
        ),
      ],
      child: DevicePreview(
        enabled: kDebugMode,
        builder: (context) => const WeCanApp(),
      ),
    ),
  );
}

/// The bundled fonts are under the SIL Open Font License, which asks that
/// the licence travel with the app. Flutter shows it on the licences page.
void _registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Inter', 'assets/fonts/Inter-OFL.txt'),
      ('Inter Tight', 'assets/fonts/InterTight-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString(file));
    }
  });
}
