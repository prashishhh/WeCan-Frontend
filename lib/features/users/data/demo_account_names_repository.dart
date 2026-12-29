import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/domain/account_names_repository.dart';

/// Keeps the sample names until the app closes, with the backend's
/// refusals.
final class DemoAccountNamesRepository implements AccountNamesRepository {
  DemoAccountNamesRepository({
    required this.clock,
    this.delay = const Duration(milliseconds: 200),
    this._names = sample,
  });

  final DateTime Function() clock;
  final Duration delay;
  AccountNames _names;

  static const sample = AccountNames(
    displayName: 'Aayush',
    username: 'aayush.c',
  );

  /// Names somebody else has, to see what happens then.
  static const taken = {'aayush', 'asha', 'priya', 'riya', 'suman'};

  static final _ofTheTeam = RegExp(
    r'\b(we ?can|admin|support|official|moderator)',
    caseSensitive: false,
  );

  static AppException _refuse(String code, {int status = 400}) =>
      AppException(AppFailure.validation, statusCode: status, code: code);

  @override
  Future<AccountNames> names() async {
    await Future<void>.delayed(delay);
    return _names;
  }

  @override
  Future<void> changeDisplayName(String name) async {
    await Future<void>.delayed(delay);
    final next = name.trim();
    if (next == _names.displayName && !_names.needsDisplayName) return;
    if (!_names.canChangeDisplayName(clock())) {
      throw _refuse('change_too_soon', status: 409);
    }
    if (next.isEmpty || next.length > AccountNames.longestDisplayName) {
      throw _refuse('invalid_display_name');
    }
    if (_ofTheTeam.hasMatch(next)) throw _refuse('name_not_allowed');
    _names = AccountNames(
      displayName: next,
      username: _names.username,
      displayNameFrom: clock().add(AccountNames.displayNameStays),
      usernameFrom: _names.usernameFrom,
      needsUsername: _names.needsUsername,
    );
  }

  @override
  Future<void> changeUsername(String username) async {
    await Future<void>.delayed(delay);
    if (username == _names.username && !_names.needsUsername) return;
    if (!_names.canChangeUsername(clock())) {
      throw _refuse('change_too_soon', status: 409);
    }
    switch (_check(username)) {
      case UsernameAvailability.available:
        break;
      case UsernameAvailability.taken:
        throw _refuse('username_unavailable', status: 409);
      case UsernameAvailability.notAllowed:
        throw _refuse('name_not_allowed');
    }
    _names = AccountNames(
      displayName: _names.displayName,
      username: username,
      displayNameFrom: _names.displayNameFrom,
      usernameFrom: clock().add(AccountNames.usernameStays),
      needsDisplayName: _names.needsDisplayName,
    );
  }

  @override
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  }) async {
    await Future<void>.delayed(delay);
    return _check(username);
  }

  static UsernameAvailability _check(String username) {
    if (UsernameRules.check(username) != null ||
        _ofTheTeam.hasMatch(username)) {
      return UsernameAvailability.notAllowed;
    }
    return taken.contains(username)
        ? UsernameAvailability.taken
        : UsernameAvailability.available;
  }
}
