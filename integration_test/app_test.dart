import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:we_can/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('the app launches into Get Started on a new device', (
    tester,
  ) async {
    final flutterHandler = FlutterError.onError;
    final platformHandler = PlatformDispatcher.instance.onError;
    app.main();
    // Retain the test framework's error capture while exercising real startup.
    FlutterError.onError = flutterHandler;
    PlatformDispatcher.instance.onError = platformHandler;
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
  });
}
