import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/users/domain/account_names.dart';

/// Reads and changes the person's public names.
///
/// Failures are thrown as `AppException`. A change is refused with
/// `name_not_allowed`, `username_unavailable`, `change_too_soon`,
/// `invalid_display_name` or `invalid_username`.
abstract interface class AccountNamesRepository {
  Future<AccountNames> names();

  /// The same name again starts no wait.
  Future<void> changeDisplayName(String name);
  Future<void> changeUsername(String username);

  /// Whether [username] is free. It reserves nothing, so a change can still
  /// find it taken. Completing [cancel] drops the request.
  Future<UsernameAvailability> checkUsername(
    String username, {
    Future<void>? cancel,
  });
}
