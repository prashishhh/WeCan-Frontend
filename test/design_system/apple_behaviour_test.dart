import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_scroll_behavior.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/press_feedback.dart';
import 'package:we_can/design_system/widgets/feedback/staggered_entrance.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  double scale(WidgetTester tester) {
    final found = find.descendant(
      of: find.byType(PressFeedback),
      matching: find.byType(ScaleTransition),
    );
    if (found.evaluate().isEmpty) return 1;
    return tester.widget<ScaleTransition>(found).scale.value;
  }

  testWidgets('a pressed button shrinks and dims, then springs back', (
    tester,
  ) async {
    await tester.pumpWidget(_host(WeCanButton(label: 'Go', onPressed: () {})));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(AppMotion.fast);
    expect(scale(tester), closeTo(AppMotion.pressedScale, 0.001));
    expect(
      tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byType(PressFeedback),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value,
      closeTo(AppMotion.pressedOpacity, 0.001),
    );

    await gesture.up();
    var largest = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      largest = scale(tester) > largest ? scale(tester) : largest;
    }
    // The spring overshoots a touch past rest, then settles exactly at rest.
    expect(largest, greaterThan(1));
    expect(largest, lessThan(1.01));
    await tester.pumpAndSettle();
    expect(scale(tester), closeTo(1, 0.0001));
  });

  testWidgets('with reduce motion on, a pressed button only dims', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _host(WeCanButton(label: 'Go', onPressed: () {})),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(AppMotion.fast);
    expect(scale(tester), 1);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('content enters once, staggered, and ends in place', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const StaggeredEntrance(
          children: [Text('first'), Text('second'), Text('third')],
        ),
      ),
    );
    double opacity(String text) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity('first'), greaterThan(opacity('third')));
    await tester.pumpAndSettle();
    expect(opacity('first'), 1);
    expect(opacity('third'), 1);
    final settled = tester.getTopLeft(find.text('third'));

    await tester.pumpWidget(
      _host(
        const StaggeredEntrance(
          children: [Text('first'), Text('second'), Text('third')],
        ),
      ),
    );
    await tester.pump();
    expect(opacity('third'), 1, reason: 'a rebuild must not replay it');
    expect(tester.getTopLeft(find.text('third')), settled);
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
    // Primary, dark and onFeature are main actions; the others are not.
    expect(haptics, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.lightImpact',
    ]);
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

  test('each haptic has its own meaning', () async {
    final calls = <Object?>[];
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call.arguments);
          return null;
        });
    await AppHaptics.tap();
    await AppHaptics.selection();
    await AppHaptics.success();
    await AppHaptics.error();
    expect(calls.toSet(), hasLength(4));
  });

  testWidgets('press animation repaints without rebuilding the button', (
    tester,
  ) async {
    var builds = 0;
    await tester.pumpWidget(
      _host(
        PressFeedback(
          pressed: false,
          child: Builder(
            builder: (context) {
              builds++;
              return const SizedBox(width: 100, height: 50);
            },
          ),
        ),
      ),
    );
    final before = builds;
    await tester.pumpWidget(
      _host(
        PressFeedback(
          pressed: true,
          child: Builder(
            builder: (context) {
              builds++;
              return const SizedBox(width: 100, height: 50);
            },
          ),
        ),
      ),
    );
    final afterPress = builds;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(afterPress - before, lessThanOrEqualTo(1));
    expect(builds, afterPress, reason: 'animation frames must not rebuild');
  });
}
