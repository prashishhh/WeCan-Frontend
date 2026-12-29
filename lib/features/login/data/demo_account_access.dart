import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/login/domain/device_session.dart';
import 'package:we_can/features/login/domain/session_repository.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/login/domain/sign_in_methods_repository.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';

/// Invented devices and ways to sign in, kept until the app closes, with
/// the backend's refusals.
final class DemoAccountAccess
    implements SessionRepository, SignInMethodsRepository {
  DemoAccountAccess({
    required this._clock,
    required this._isRecentlySignedIn,
    this.delay = const Duration(milliseconds: 200),
    this.device = 'iPhone',
    this._methods = const SignInMethods(
      hasPassword: true,
      providers: [IdentityProvider.google],
    ),
  });

  final DateTime Function() _clock;

  /// Whether the last sign-in is young enough for a change.
  final bool Function() _isRecentlySignedIn;
  final Duration delay;

  /// What kind of phone the demo says it runs on.
  final String device;
  SignInMethods _methods;

  /// Refused as too common, to see what happens then.
  static const commonPassword = 'password123456789';

  late final List<DeviceSession> _devices = [
    DeviceSession(
      id: 'this-phone',
      device: device,
      signedInAt: _clock(),
      lastUsedAt: _clock(),
      isCurrent: true,
    ),
    DeviceSession(
      id: 'other-phone',
      device: device == 'iPhone' ? 'Android device' : 'iPhone',
      signedInAt: _clock().subtract(const Duration(days: 12)),
      lastUsedAt: _clock().subtract(const Duration(days: 1)),
      isCurrent: false,
    ),
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  static AppException _refuse(
    String code, {
    AppFailure failure = AppFailure.validation,
    int status = 409,
  }) => AppException(failure, statusCode: status, code: code);

  @override
  Future<List<DeviceSession>> devices() async {
    await _wait();
    return List.unmodifiable(_devices);
  }

  @override
  Future<void> signOutDevice(String id) async {
    await _wait();
    final before = _devices.length;
    _devices.removeWhere((one) => one.id == id);
    if (_devices.length == before) {
      throw _refuse('not_found', failure: AppFailure.notFound, status: 404);
    }
  }

  @override
  Future<void> signOutOthers() async {
    await _wait();
    _devices.removeWhere((one) => !one.isCurrent);
  }

  @override
  Future<SignInMethods> methods() async {
    await _wait();
    return _methods;
  }

  void _needRecentSignIn() {
    if (_isRecentlySignedIn()) return;
    throw _refuse(
      'recent_sign_in_required',
      failure: AppFailure.forbidden,
      status: 403,
    );
  }

  @override
  Future<void> remove(IdentityProvider provider) async {
    await _wait();
    _needRecentSignIn();
    if (!_methods.canRemove(provider)) throw _refuse('last_sign_in_method');
    _methods = SignInMethods(
      hasPassword: _methods.hasPassword,
      providers: [
        for (final other in _methods.providers)
          if (other != provider) other,
      ],
    );
  }

  @override
  Future<void> addPassword(String password) async {
    await _wait();
    _needRecentSignIn();
    if (_methods.hasPassword) throw _refuse('password_already_set');
    if (!PasswordRules.hasValidLength(password)) {
      throw _refuse(
        password.length < PasswordRules.minLength
            ? 'password_too_short'
            : 'password_too_long',
        status: 400,
      );
    }
    if (password == commonPassword) {
      throw _refuse('password_blocked', status: 400);
    }
    _methods = SignInMethods(hasPassword: true, providers: _methods.providers);
  }
}
