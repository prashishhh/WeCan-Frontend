import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/config/app_environment.dart';

/// Supplies the validated configuration. Startup replaces it with the
/// values read from the build's defines.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('AppConfig must be supplied by bootstrap.'),
);

/// Compile-time configuration, validated once at startup.
///
/// Every value is public: define files ship inside the app, so they never
/// hold secrets.
final class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.loggingEnabled,
    required this.privacyPolicyUrl,
    required this.termsOfServiceUrl,
  });

  /// Builds a configuration from raw define values and throws a
  /// [FormatException] when any value is unsafe for the chosen environment.
  factory AppConfig.fromValues({
    String environment = 'development',
    String apiBaseUrl = '',
    String loggingEnabled = 'false',
    String privacyPolicyUrl = '',
    String termsOfServiceUrl = '',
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
      privacyPolicyUrl: _documentUrl(
        'PRIVACY_POLICY_URL',
        privacyPolicyUrl,
        env,
        developmentDefault: 'https://wecan.example.invalid/privacy',
      ),
      termsOfServiceUrl: _documentUrl(
        'TERMS_OF_SERVICE_URL',
        termsOfServiceUrl,
        env,
        developmentDefault: 'https://wecan.example.invalid/terms',
      ),
    );
  }

  /// Validates a public legal document address. Only HTTPS without
  /// credentials is accepted; outside development the host must be real.
  static Uri _documentUrl(
    String name,
    String value,
    AppEnvironment env, {
    required String developmentDefault,
  }) {
    final raw = value.isEmpty && env == AppEnvironment.development
        ? developmentDefault
        : value;
    final uri = Uri.tryParse(raw);
    final valid =
        uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasFragment &&
        (env == AppEnvironment.development ||
            !(uri.host == 'localhost' ||
                uri.host.endsWith('.invalid') ||
                uri.host.endsWith('.example') ||
                uri.host == 'example.com'));
    if (!valid) {
      throw FormatException('$name must be an HTTPS address of a real host.');
    }
    return uri;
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
    privacyPolicyUrl: const String.fromEnvironment('PRIVACY_POLICY_URL'),
    termsOfServiceUrl: const String.fromEnvironment('TERMS_OF_SERVICE_URL'),
  );

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final bool loggingEnabled;

  /// Public page with the privacy policy, opened from the legal notice.
  final Uri privacyPolicyUrl;

  /// Public page with the terms of service, opened from the legal notice.
  final Uri termsOfServiceUrl;
}
