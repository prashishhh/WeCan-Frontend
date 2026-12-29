import 'package:we_can/features/login/domain/device_session.dart';

/// The devices signed in to the account. Signing out this one is part of
/// `LoginRepository`.
///
/// Failures are thrown as `AppException`.
abstract interface class SessionRepository {
  /// The last one used comes first.
  Future<List<DeviceSession>> devices();

  /// Throws `AppFailure.notFound` when that device is signed out already.
  Future<void> signOutDevice(String id);

  /// Leaves only this device signed in.
  Future<void> signOutOthers();
}
