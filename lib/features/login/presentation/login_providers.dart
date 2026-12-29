import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/device_session.dart';
import 'package:we_can/features/login/domain/login_repository.dart';
import 'package:we_can/features/login/domain/password_reset_repository.dart';
import 'package:we_can/features/login/domain/session_repository.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/login/domain/sign_in_methods_repository.dart';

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

/// Supplies the devices signed in to the account. Startup sets it.
final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => throw StateError('SessionRepository must be supplied by bootstrap.'),
);

/// The devices signed in to the account. Read again after each change.
final deviceSessionsProvider = FutureProvider.autoDispose<List<DeviceSession>>(
  (ref) => ref.watch(sessionRepositoryProvider).devices(),
  // A failure is shown with a button to try again, never retried unseen.
  retry: (_, _) => null,
);

/// Supplies the ways into the account. Startup sets it.
final signInMethodsRepositoryProvider = Provider<SignInMethodsRepository>(
  (ref) => throw StateError(
    'SignInMethodsRepository must be supplied by bootstrap.',
  ),
);

/// The ways into the account. Read again after each change.
final signInMethodsProvider = FutureProvider.autoDispose<SignInMethods>(
  (ref) => ref.watch(signInMethodsRepositoryProvider).methods(),
  retry: (_, _) => null,
);
