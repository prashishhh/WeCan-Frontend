import 'package:we_can/features/login/domain/account.dart';
import 'package:we_can/features/login/domain/identity_check.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// Signs the person in and out and keeps their session.
///
/// Signing in happens on the backend's own page in the system's secure
/// browser sheet, so the app never sees the password; it only receives
/// tokens, which stay inside the implementation.
///
/// Failures are thrown as `AppException`; a closed or refused sign-in page
/// as `SignInCancelled`, a tap on "Forgot password?" there as
/// `PasswordResetRequested`, and a new person who used Apple or Google
/// there as `SignUpNeeded`.
abstract interface class LoginRepository {
  /// Opens the sign-in page, prefilled with [loginHint] when given, and
  /// keeps the session that results.
  ///
  /// [provider] is the Apple or Google button that led here, if any. The
  /// page then opens that provider straight away, without a second tap.
  Future<void> signIn({String? loginHint, IdentityProvider? provider});

  /// Asks the signed-in person to sign in once more, before a step that
  /// needs a fresh sign-in. The new session takes the place of the old one,
  /// so the phone does not count twice.
  ///
  /// Signing in to another account changes nothing: the step was meant for
  /// this one.
  Future<IdentityCheck> confirmIdentity();

  /// Whether a session is stored on this device. It may still have ended
  /// on the server; [currentAccount] finds out.
  Future<bool> hasSession();

  /// The signed-in person. Throws `AppException` with
  /// `AppFailure.unauthorized` once the session has ended, after
  /// forgetting it.
  Future<Account> currentAccount();

  /// Ends this device's session on the server and forgets it here. The
  /// local session is forgotten even when the server cannot be reached.
  Future<void> signOut();
}
