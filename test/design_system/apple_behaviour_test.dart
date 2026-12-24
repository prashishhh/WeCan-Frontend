import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_scroll_behavior.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('a pressed button shrinks and dims, then springs back', (
    tester,
  ) async {
    await tester.pumpWidget(_host(WeCanButton(label: 'Go', onPressed: () {})));
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(AppMotion.fast);
    expect(scale(), AppMotion.pressedScale);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      AppMotion.pressedOpacity,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scale(), 1);
  });

  testWidgets('only main buttons vibrate', (tester) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    for (final kind in WeCanButtonKind.values) {
      await tester.pumpWidget(
        _host(WeCanButton(label: kind.name, kind: kind, onPressed: () {})),
      );
      await tester.tap(find.text(kind.name));
      await tester.pumpAndSettle();
    }
    expect(haptics, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('buttons have no ripple', (tester) async {
    expect(AppTheme.light.splashFactory, NoSplash.splashFactory);
    expect(AppTheme.dark.splashFactory, NoSplash.splashFactory);
  });

  testWidgets('text field label sits above the field and errors show below', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          child: WeCanTextField(label: 'Email', error: 'Enter an email'),
        ),
      ),
    );
    final label = tester.getRect(find.text('Email'));
    final field = tester.getRect(find.byType(EditableText));
    expect(label.bottom, lessThan(field.top));
    expect(find.text('Enter an email'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'a@b.c');
    await tester.pump();
    expect(tester.getRect(find.text('Email')), label);
  });

  test('every platform slides screens in like iPhone', () {
    final builders = AppTheme.light.pageTransitionsTheme.builders;
    for (final platform in TargetPlatform.values) {
      expect(
        builders[platform].runtimeType.toString(),
        'CupertinoPageTransitionsBuilder',
      );
    }
  });

  testWidgets('scrolling bounces on Android too', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );
    final physics = const AppScrollBehavior().getScrollPhysics(context);
    expect(physics, isA<BouncingScrollPhysics>());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
