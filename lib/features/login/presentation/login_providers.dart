import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/login_repository.dart';
import 'package:we_can/features/login/domain/password_reset_repository.dart';

/// Supplies sign-in and the session. Startup replaces it with the remote
/// or demo implementation.
final loginRepositoryProvider = Provider<LoginRepository>(
  (ref) => throw StateError('LoginRepository must be supplied by bootstrap.'),
);

/// The signed-in person, read once per screen that shows them.
final currentAccountProvider = FutureProvider.autoDispose<Account>(
  (ref) => ref.watch(loginRepositoryProvider).currentAccount(),
);

/// Supplies forgotten-password resets. Startup replaces it with the remote
/// or demo implementation.
final passwordResetRepositoryProvider = Provider<PasswordResetRepository>(
  (ref) => throw StateError(
    'PasswordResetRepository must be supplied by bootstrap.',
  ),
);
