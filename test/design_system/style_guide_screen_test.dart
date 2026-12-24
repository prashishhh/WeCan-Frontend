import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/preview/style_guide_screen.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

void main() {
  for (final (label, size, scale) in [
    ('small iPhone', const Size(320, 568), 1.0),
    ('iPhone', const Size(393, 852), 1.0),
    ('Android phone', const Size(412, 915), 1.0),
    ('iPhone at largest text', const Size(393, 852), 2.0),
  ]) {
    testWidgets('style guide fits on: $label without overflow', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: scale,
            maxScaleFactor: scale,
            child: child!,
          ),
          home: const StyleGuideScreen(),
        ),
      );
      final list = find.byType(Scrollable).first;
      for (var i = 0; i < 40; i++) {
        await tester.drag(list, const Offset(0, -500));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('dark mode switch changes the theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const StyleGuideScreen()),
    );
    Color background() =>
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor ??
        Theme.of(tester.element(find.byType(ListView))).scaffoldBackgroundColor;
    expect(background(), AppTheme.light.scaffoldBackgroundColor);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(background(), AppTheme.dark.scaffoldBackgroundColor);
  });
}
