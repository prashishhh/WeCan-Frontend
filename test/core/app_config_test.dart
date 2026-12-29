import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/config/app_environment.dart';

const _legal = (
  privacy: 'https://we-can.test/privacy',
  terms: 'https://we-can.test/terms',
);

void main() {
  test('development defaults are safe and logging is opt-in', () {
    final config = AppConfig.fromValues();
    expect(config.environment, AppEnvironment.development);
    expect(config.apiBaseUrl.toString(), 'http://127.0.0.1:5080/');
    expect(config.loggingEnabled, isFalse);
  });

  test('development on Android uses the emulator address of the host', () {
    final config = AppConfig.fromValues(android: true);
    expect(config.apiBaseUrl.toString(), 'http://10.0.2.2:5080/');
  });

  test('production accepts an explicit HTTPS API', () {
    final config = AppConfig.fromValues(
      environment: 'production',
      apiBaseUrl: 'https://api.we-can.test/v1',
      privacyPolicyUrl: _legal.privacy,
      termsOfServiceUrl: _legal.terms,
      supportEmail: 'help@we-can.test',
    );
    expect(config.apiBaseUrl.toString(), 'https://api.we-can.test/v1/');
  });

  test('invalid environments and logging fail fast', () {
    expect(
      () => AppConfig.fromValues(environment: 'prod'),
      throwsFormatException,
    );
    expect(
      () => AppConfig.fromValues(loggingEnabled: 'yes'),
      throwsFormatException,
    );
  });

  test('production rejects missing, unsafe and credential-bearing URLs', () {
    for (final url in [
      '',
      'http://api.we-can.test',
      'https://api.example.invalid',
      'https://localhost',
      'https://user:secret@api.we-can.test',
      'https://api.we-can.test?token=secret',
      'https://api.we-can.test#fragment',
    ]) {
      expect(
        () => AppConfig.fromValues(environment: 'production', apiBaseUrl: url),
        throwsFormatException,
        reason: url,
      );
    }
    expect(
      () => AppConfig.fromValues(
        environment: 'production',
        apiBaseUrl: 'https://api.we-can.test',
        loggingEnabled: 'true',
      ),
      throwsFormatException,
    );
  });

  test('staging requires an explicit HTTPS endpoint', () {
    expect(
      () => AppConfig.fromValues(environment: 'staging'),
      throwsFormatException,
    );
    expect(
      () => AppConfig.fromValues(
        environment: 'staging',
        apiBaseUrl: 'http://api.we-can.test',
      ),
      throwsFormatException,
    );
  });

  test('legal pages default safely in development only', () {
    final config = AppConfig.fromValues();
    expect(config.privacyPolicyUrl.scheme, 'https');
    expect(config.termsOfServiceUrl.scheme, 'https');
    expect(
      () => AppConfig.fromValues(
        environment: 'production',
        apiBaseUrl: 'https://api.we-can.test',
      ),
      throwsFormatException,
    );
  });

  test('the support address must be real outside development', () {
    expect(AppConfig.fromValues().supportEmail, endsWith('.invalid'));
    for (final address in [
      '',
      'help',
      'help@example.com',
      'support@wecan.example.invalid',
      'help@we-can.test?subject=hi',
      'help@we-can.test,other@we-can.test',
    ]) {
      expect(
        () => AppConfig.fromValues(
          environment: 'production',
          apiBaseUrl: 'https://api.we-can.test',
          privacyPolicyUrl: _legal.privacy,
          termsOfServiceUrl: _legal.terms,
          supportEmail: address,
        ),
        throwsFormatException,
        reason: address,
      );
    }
  });

  test('legal pages must be HTTPS without credentials', () {
    for (final url in [
      'http://we-can.test/privacy',
      'https://user:secret@we-can.test/privacy',
      'https://we-can.test/privacy#top',
      'javascript:alert(1)',
      'https://wecan.example.invalid/privacy',
    ]) {
      expect(
        () => AppConfig.fromValues(
          environment: 'production',
          apiBaseUrl: 'https://api.we-can.test',
          privacyPolicyUrl: url,
          termsOfServiceUrl: _legal.terms,
          supportEmail: 'help@we-can.test',
        ),
        throwsFormatException,
        reason: url,
      );
    }
  });
}
