import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/get_started_prototype.dart';

void main() {
  Widget host({
    VoidCallback? create,
    VoidCallback? signIn,
    bool reduceMotion = false,
  }) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(393, 852),
        disableAnimations: reduceMotion,
      ),
      child: GetStartedPrototype(
        logo: const SizedBox(width: 100, height: 64),
        onCreateAccount: create ?? () {},
        onSignIn: signIn ?? () {},
      ),
    ),
  );

  for (final size in const [Size(320, 568), Size(393, 852), Size(412, 915)]) {
    testWidgets('fits a ${size.width.round()}-wide phone', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      expect(find.text('Create an account'), findsOneWidget);
    });
  }

  testWidgets('buttons lead to sign up and sign in', (tester) async {
    var created = 0;
    var signedIn = 0;
    await tester.pumpWidget(
      host(create: () => created++, signIn: () => signedIn++),
    );
    await tester.tap(find.text('Create an account'));
    await tester.tap(find.text('I have an account'));
    await tester.pump(const Duration(milliseconds: 500));
    expect((created, signedIn), (1, 1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the screen is still: nothing animates', (tester) async {
    await tester.pumpWidget(host());
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
