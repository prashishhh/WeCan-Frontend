import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/we_can_wordmark.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

Widget _host({
  required bool idle,
  bool reduceMotion = false,
  ThemeData? theme,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Center(
      child: WeCanWordmark(semanticLabel: 'WE CAN', idle: idle),
    ),
  ),
);

void main() {
  testWidgets('idle eyes keep moving on their own', (tester) async {
    await tester.pumpWidget(_host(idle: true));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('without idle the wordmark rests until touched', (tester) async {
    await tester.pumpWidget(_host(idle: false));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduce motion stops the idle movement', (tester) async {
    await tester.pumpWidget(_host(idle: true, reduceMotion: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('draws in dark mode and reads its label', (tester) async {
    await tester.pumpWidget(_host(idle: true, theme: AppTheme.dark));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('WE CAN'), findsOneWidget);
  });
}
