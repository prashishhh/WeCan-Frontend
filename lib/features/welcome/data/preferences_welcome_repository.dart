import 'package:shared_preferences/shared_preferences.dart';
import 'package:we_can/features/welcome/domain/welcome_repository.dart';

/// Stores the Get Started flag in the platform's app preferences
/// (NSUserDefaults on iOS, SharedPreferences on Android).
///
/// Preferences are not encrypted, so only this non-sensitive flag may be
/// kept here; credentials and tokens belong in secure storage.
final class PreferencesWelcomeRepository implements WelcomeRepository {
  PreferencesWelcomeRepository(this._preferences);

  final SharedPreferencesAsync _preferences;

  /// Preference key. Versioned so a future redesign can show Get Started
  /// again by changing it.
  static const seenKey = 'welcome.get_started_seen.v1';

  @override
  Future<bool> hasSeenGetStarted() async =>
      await _preferences.getBool(seenKey) ?? false;

  @override
  Future<void> markGetStartedSeen() => _preferences.setBool(seenKey, true);
}
