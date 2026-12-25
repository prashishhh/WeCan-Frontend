import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/app/router/app_router.dart';
import 'package:we_can/app/router/route_names.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

void main() {
  testWidgets(
    'application starts at named foundation route without a backend',
    (tester) async {
      final router = createAppRouter(initialLocation: RoutePaths.foundation);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appRouterProvider.overrideWithValue(router)],
          child: const WeCanApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        router.namedLocation(RouteNames.foundation),
        RoutePaths.foundation,
      );
      expect(find.text('WE CAN'), findsOneWidget);
      expect(find.text('Life Happens Around You.'), findsOneWidget);
      expect(
        find.text('Flutter frontend foundation is running.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Verify foundation'));
      await tester.pump();
      expect(
        find.text('Foundation ready. No backend connection required.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    },
  );

  testWidgets('unknown route renders fallback and can return home', (
    tester,
  ) async {
    final router = createAppRouter(initialLocation: '/missing');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appRouterProvider.overrideWithValue(router)],
        child: const WeCanApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Return to foundation'));
    await tester.pumpAndSettle();
    expect(find.text('WE CAN'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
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

  testWidgets('small viewport and large text remain scrollable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final router = createAppRouter(initialLocation: RoutePaths.foundation);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appRouterProvider.overrideWithValue(router)],
        child: const WeCanApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Verify foundation'));
    expect(tester.takeException(), isNull);
  });
}
