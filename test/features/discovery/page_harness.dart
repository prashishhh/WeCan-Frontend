import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';

/// 10:00 on Sunday 27 December in Nepal.
final harnessNow = DateTime.utc(2026, 12, 27, 4, 15);

/// Loads the real letters, so that overflow checks mean something.
Future<void> loadFonts() async {
  for (final (family, file) in [
    ('Inter', 'assets/fonts/Inter.ttf'),
    ('Inter Tight', 'assets/fonts/InterTight.ttf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(file))).load();
  }
}

typedef Look = ({String name, bool isDark, double scale, Size size});

/// Every look a page has to work in: light, dark, a small phone and very
/// large text.
const List<Look> looks = [
  (name: 'in the light', isDark: false, scale: 1.0, size: Size(390, 844)),
  (name: 'in the dark', isDark: true, scale: 1.0, size: Size(390, 844)),
  (name: 'on a small phone', isDark: false, scale: 1.0, size: Size(320, 568)),
  (name: 'in large text', isDark: false, scale: 3.0, size: Size(320, 568)),
];

/// Shows [page] alone, with the repositories in [overrides].
Future<void> showPage(
  WidgetTester tester,
  Widget page, {
  required List<Override> overrides,
  DateTime Function()? clock,
  bool isDark = false,
  double scale = 1,
  Size size = const Size(390, 844),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(clock ?? () => harnessNow),
        ...overrides,
      ],
      child: MaterialApp(
        theme: isDark ? AppTheme.dark : AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// The name of a page that could not load, for [checkLooks].
const noConnection = 'no connection';

/// Shows each of [pages] in every look and checks that it fits and can be used.
void checkLooks(
  Map<String, Widget Function()> pages,
  Future<void> Function(WidgetTester tester, Widget page, Look look) show,
) {
  for (final look in looks) {
    group('fits ${look.name}', () {
      for (final MapEntry(key: name, value: page) in pages.entries) {
        testWidgets(name, (tester) async {
          await show(tester, page(), look);
          expect(tester.takeException(), isNull);
          // Otherwise only the page about a failure was checked.
          expect(
            find.text('Try again'),
            name == noConnection ? findsOneWidget : findsNothing,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // The keyboard and its cursor must not outlive the test.
          await tester.pumpWidget(const SizedBox());
        });
      }
    });
  }
}

/// Brings [what] into view and presses it.
Future<void> press(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}
