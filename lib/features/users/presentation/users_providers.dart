import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/users/domain/account_leaving_repository.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/domain/account_names_repository.dart';

/// Supplies the person's public names. Overridden by the app.
final accountNamesRepositoryProvider = Provider<AccountNamesRepository>(
  (ref) =>
      throw StateError('AccountNamesRepository must be supplied by the app.'),
);

/// The person's public names. Read again after each change.
final accountNamesProvider = FutureProvider.autoDispose<AccountNames>(
  (ref) => ref.watch(accountNamesRepositoryProvider).names(),
  // A failure is shown with a button to try again, never retried unseen.
  retry: (_, _) => null,
);

/// Takes a break from the account, or deletes it. Overridden by the app.
final accountLeavingRepositoryProvider = Provider<AccountLeavingRepository>(
  (ref) =>
      throw StateError('AccountLeavingRepository must be supplied by the app.'),
);
