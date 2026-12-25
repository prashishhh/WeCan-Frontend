/// Remembers, on this device, whether the Get Started screen has been seen.
///
/// The flag is not personal data and never leaves the device. Removing the
/// app or its data shows Get Started again, which is intended.
abstract interface class WelcomeRepository {
  /// Returns whether Get Started has already been completed on this device.
  Future<bool> hasSeenGetStarted();

  /// Records that Get Started was completed.
  Future<void> markGetStartedSeen();
}
