import 'package:we_can/features/users/domain/account_deletion.dart';

/// Leaves WeCan, for a while or for good. Both sign out every device.
///
/// Failures are thrown as `AppException`. Both need a sign-in from the last
/// ten minutes and are refused with `recent_sign_in_required` otherwise.
abstract interface class AccountLeavingRepository {
  /// Hides the account until the person signs in again.
  Future<void> takeBreak();

  /// Asks for the deletion of the account.
  Future<AccountDeletion> deleteAccount();
}
