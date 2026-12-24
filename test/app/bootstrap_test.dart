import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/config/app_environment.dart';
import 'package:we_can/features/foundation/presentation/screens/foundation_screen.dart';
import 'package:we_can/main.dart' as app;

void main() {
  testWidgets(
    'real entry point validates config and bootstraps ProviderScope',
    (tester) async {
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
      final screen = find.byType(FoundationScreen);
      expect(screen, findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(screen));
      expect(
        container.read(appConfigProvider).environment,
        AppEnvironment.development,
      );
      expect(find.text('WE CAN'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
