import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/lower_edge.dart';

void main() {
  /// How far the last button of a sheet stands above the lower edge.
  Future<double> gap(
    WidgetTester tester, {
    required TargetPlatform platform,
    required double inset,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = FakeViewPadding(bottom: inset);
    addTearDown(tester.view.reset);
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: ThemeData(platform: platform),
        builder: (context, child) => LowerEdge(child: child!),
        home: Builder(
          builder: (context) {
            page = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final answer = showConfirmSheet(
      page,
      title: 'Leave?',
      message: 'Sure?',
      confirmLabel: 'Leave',
      cancelLabel: 'Not now',
      isDanger: true,
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Not now');
    final bottom = tester.getBottomLeft(button).dy;
    await tester.tap(button);
    await tester.pumpAndSettle();
    await answer;
    return 844 - bottom;
  }

  testWidgets('sheets sit low, and clear of what the phone needs', (
    tester,
  ) async {
    const iOS = TargetPlatform.iOS;
    const android = TargetPlatform.android;
    // The home indicator fills the lower 13.
    expect(await gap(tester, platform: iOS, inset: 34), closeTo(26.7, 0.1));
    expect(await gap(tester, platform: iOS, inset: 21), 24);
    expect(await gap(tester, platform: iOS, inset: 0), 16);
    expect(await gap(tester, platform: android, inset: 48), 56);
    expect(await gap(tester, platform: android, inset: 0), 16);
  });
}
