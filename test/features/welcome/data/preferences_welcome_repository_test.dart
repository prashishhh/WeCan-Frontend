import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:we_can/features/welcome/data/preferences_welcome_repository.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('a new device has not seen Get Started', () async {
    final repository = PreferencesWelcomeRepository(SharedPreferencesAsync());
    expect(await repository.hasSeenGetStarted(), isFalse);
  });

  test('completion is remembered under the versioned key only', () async {
    final preferences = SharedPreferencesAsync();
    final repository = PreferencesWelcomeRepository(preferences);
    await repository.markGetStartedSeen();
    expect(await repository.hasSeenGetStarted(), isTrue);
    expect(await preferences.getKeys(), {PreferencesWelcomeRepository.seenKey});
  });
}
