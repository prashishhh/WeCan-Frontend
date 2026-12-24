import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/config/app_environment.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('AppConfig must be supplied by bootstrap.'),
);

final class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.loggingEnabled,
  });

  factory AppConfig.fromValues({
    String environment = 'development',
    String apiBaseUrl = '',
    String loggingEnabled = 'false',
  }) {
    final selected = AppEnvironment.values.where((e) => e.name == environment);
    if (selected.isEmpty) {
      throw const FormatException(
        'APP_ENV must be development, staging or production.',
      );
    }
    final env = selected.single;
    if (loggingEnabled != 'true' && loggingEnabled != 'false') {
      throw const FormatException('ENABLE_LOGGING must be true or false.');
    }
    final url = apiBaseUrl.isEmpty && env == AppEnvironment.development
        ? 'https://api.example.invalid/'
        : apiBaseUrl;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (env != AppEnvironment.development &&
            (uri.scheme != 'https' ||
                uri.host == 'localhost' ||
                uri.host.endsWith('.invalid') ||
                uri.host.endsWith('.example') ||
                uri.host == 'example.com' ||
                uri.host == '127.0.0.1' ||
                uri.host == '::1'))) {
      throw const FormatException(
        'API_BASE_URL must be a valid API URL; staging and production require an explicit HTTPS host.',
      );
    }
    if (env == AppEnvironment.production && loggingEnabled == 'true') {
      throw const FormatException(
        'Production diagnostic logging must be disabled.',
      );
    }
    return AppConfig._(
      environment: env,
      apiBaseUrl: uri.replace(
        path: uri.path.endsWith('/') ? uri.path : '${uri.path}/',
      ),
      loggingEnabled: loggingEnabled == 'true',
    );
  }

  factory AppConfig.fromEnvironment() => AppConfig.fromValues(
    environment: const String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    loggingEnabled: const String.fromEnvironment(
      'ENABLE_LOGGING',
      defaultValue: 'false',
    ),
  );

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final bool loggingEnabled;
}
