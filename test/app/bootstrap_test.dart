import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:we_can/app/bootstrap.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/config/app_environment.dart';
import 'package:we_can/features/welcome/presentation/launch/launch_screen.dart';
import 'package:we_can/main.dart' as app;

void main() {
  testWidgets('real entry point validates config and opens the launch flow', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final flutterHandler = FlutterError.onError;
    final platformHandler = PlatformDispatcher.instance.onError;
    try {
      app.main();
    } finally {
      // Preserve framework capture so failures still fail this test.
      FlutterError.onError = flutterHandler;
      PlatformDispatcher.instance.onError = platformHandler;
    }
    await tester.pumpAndSettle();
    final screen = find.byType(LaunchScreen);
    expect(screen, findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(screen));
    expect(
      container.read(appConfigProvider).environment,
      AppEnvironment.development,
    );
    // A new device lands on Get Started after the logo animation.
    expect(find.text('Continue'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Device Preview shows only in debug browser and desktop runs', () {
    expect(showDevicePreview(web: true), isTrue);
    expect(showDevicePreview(platform: TargetPlatform.macOS), isTrue);
    expect(showDevicePreview(platform: TargetPlatform.iOS), isFalse);
    expect(showDevicePreview(platform: TargetPlatform.android), isFalse);
    expect(showDevicePreview(debug: false, web: true), isFalse);
  });

  test('demo sign-up only runs in debug builds that ask for it', () {
    expect(useDemoRegistration(debug: true, requested: true), isTrue);
    expect(useDemoRegistration(debug: true, requested: false), isFalse);
    expect(useDemoRegistration(debug: false, requested: true), isFalse);
  });
}
