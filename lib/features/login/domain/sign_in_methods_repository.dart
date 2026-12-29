import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// Reads and changes the ways into the account. A password is changed with
/// `PasswordResetRepository`.
///
/// Failures are thrown as `AppException`. Both changes need a sign-in from
/// the last ten minutes and are refused with `recent_sign_in_required`
/// otherwise.
abstract interface class SignInMethodsRepository {
  Future<SignInMethods> methods();

  /// Refused with `last_sign_in_method` when it is the only way in.
  Future<void> remove(IdentityProvider provider);

  /// Adds a password to an account without one. Refused with
  /// `password_too_short`, `password_too_long`, `password_blocked`,
  /// `password_already_set` or `sign_in_contact_required`.
  Future<void> addPassword(String password);
}
