import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:we_can/login_intro.dart';

void main() {
  Widget screen({bool reduced = false}) => MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      disableAnimations: reduced,
    ),
    child: const Directionality(
      textDirection: TextDirection.ltr,
      child: LoginIntro(child: Text('Login')),
    ),
  );

  testWidgets('plays the scene once before showing login', (tester) async {
    await tester.runAsync(() async {
      await AssetLottie(
        'assets/login_prototype/Scene.json',
        bundle: rootBundle,
      ).load();
    });
    await tester.pumpWidget(screen());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Lottie), findsOneWidget);
    expect(find.text('Login'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(find.byType(Lottie), findsNothing);
  });

  testWidgets('reduced motion opens login immediately', (tester) async {
    await tester.pumpWidget(screen(reduced: true));
    expect(find.text('Login'), findsOneWidget);
    expect(find.byType(Lottie), findsNothing);
  });
}
