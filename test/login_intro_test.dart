import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/login_intro.dart';
import 'package:we_can/we_can_logo.dart';

void main() {
  Widget screen({bool reduced = false}) => MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      disableAnimations: reduced,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: LoginIntro(
        builder: (logo) => Column(children: [logo, const Text('Login')]),
      ),
    ),
  );

  final mark = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is WeCanLogo,
  );

  testWidgets('draws once and lands in the login logo slot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(screen());
    await tester.pump(const Duration(milliseconds: 450));
    final painter = tester.widget<CustomPaint>(mark).painter! as WeCanLogo;
    expect(painter.progress, inExclusiveRange(0, 1));
    expect(tester.getCenter(mark), const Offset(195, 422));
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      0,
    );
    await tester.pump(const Duration(milliseconds: 1350));
    expect(
      (tester.widget<CustomPaint>(mark).painter! as WeCanLogo).progress,
      1,
    );
    expect(tester.getCenter(mark), const Offset(195, 422));
    await tester.pump(const Duration(milliseconds: 280));
    expect(tester.getCenter(mark).dy, inExclusiveRange(24, 422));
    await tester.pumpAndSettle();
    expect(tester.getCenter(mark), const Offset(195, 24));
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      1,
    );
    await tester.pumpWidget(screen());
    expect(tester.getSize(mark).height, 48);
  });

  testWidgets('reduced motion opens login immediately', (tester) async {
    await tester.pumpWidget(screen(reduced: true));
    expect(tester.getSize(mark).height, 48);
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      1,
    );
  });
}
