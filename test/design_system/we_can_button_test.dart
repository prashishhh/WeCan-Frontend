import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

void main() {
  testWidgets('enabled button invokes callback; disabled button does not', (
    tester,
  ) async {
    var calls = 0;
    Widget host(VoidCallback? callback) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: WeCanButton(label: 'Action', onPressed: callback),
      ),
    );
    await tester.pumpWidget(host(() => calls++));
    await tester.tap(find.text('Action'));
    expect(calls, 1);
    await tester.pumpWidget(host(null));
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('Action'));
    expect(calls, 1);
  });
}
