import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/dancing_wordmark.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

Widget _host({Object? occasion, bool reduceMotion = false, ThemeData? theme}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(
          child: DancingWordmark(semanticLabel: 'WE CAN', occasion: occasion),
        ),
      ),
    );

void main() {
  Future<void> dances(WidgetTester tester, {required int times}) async {
    await tester.pump(DancingWordmark.cycle * (times - 0.1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(DancingWordmark.cycle * 0.2);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  }

  testWidgets('dances twice on arrival and then rests', (tester) async {
    await tester.pumpWidget(_host());
    await dances(tester, times: 2);
  });

  testWidgets('dances once for a tap and for a new occasion', (tester) async {
    await tester.pumpWidget(_host(occasion: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DancingWordmark));
    await tester.pump();
    await dances(tester, times: 1);
    await tester.pumpWidget(_host(occasion: 1));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(_host(occasion: 2));
    await tester.pump();
    await dances(tester, times: 1);
  });

  testWidgets('stays still with reduce motion', (tester) async {
    await tester.pumpWidget(_host(occasion: 1, reduceMotion: true));
    await tester.tap(find.byType(DancingWordmark));
    await tester.pumpWidget(_host(occasion: 2, reduceMotion: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('draws in dark mode and reads its label', (tester) async {
    await tester.pumpWidget(_host(theme: AppTheme.dark));
    await tester.pump(DancingWordmark.cycle ~/ 2);
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('WE CAN'), findsOneWidget);
  });
}
