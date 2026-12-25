import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/app/router/app_router.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

/// Lets transitions finish. The wordmark's eyes keep moving on this screen,
/// so the test cannot wait for every animation to stop.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpAt(WidgetTester tester, String location) async {
  final router = createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appRouterProvider.overrideWithValue(router)],
      child: const WeCanApp(),
    ),
  );
  await _settle(tester);
}

void main() {
  testWidgets('home is the screen that starts registration', (tester) async {
    await _pumpAt(tester, RoutePaths.startRegistration);
    expect(find.text('Get started with'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('Verify code without its details goes back to the start', (
    tester,
  ) async {
    await _pumpAt(tester, RoutePaths.verifyCode);
    expect(find.text('Enter the code'), findsNothing);
    expect(find.text('Get started with'), findsOneWidget);
  });

  testWidgets('unknown route renders fallback and can return home', (
    tester,
  ) async {
    await _pumpAt(tester, '/missing');
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Go to start'));
    await _settle(tester);
    expect(find.text('Get started with'), findsOneWidget);
  });

  test('light and dark themes use Material 3 semantic roles', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(AppTheme.light.brightness, Brightness.light);
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final scheme = theme.colorScheme;
      final a = scheme.primary.computeLuminance();
      final b = scheme.onPrimary.computeLuminance();
      final contrast = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
      expect(contrast, greaterThanOrEqualTo(4.5));
    }
  });
}
