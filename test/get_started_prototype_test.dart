import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/get_started_prototype.dart';

void main() {
  Widget host({VoidCallback? onContinue}) => MaterialApp(
    home: GetStartedPrototype(
      logo: const SizedBox(width: 130, height: 76),
      onContinue: onContinue ?? () {},
    ),
  );

  for (final size in const [Size(320, 568), Size(393, 852), Size(412, 915)]) {
    testWidgets('fits a ${size.width.round()}-wide phone', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host());
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.bySemanticsLabel('WE CAN'), findsOneWidget);
    });
  }

  testWidgets('Continue moves on', (tester) async {
    var continued = 0;
    await tester.pumpWidget(host(onContinue: () => continued++));
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(continued, 1);
  });

  testWidgets('the screen is still: nothing animates', (tester) async {
    await tester.pumpWidget(host());
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
