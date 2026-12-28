import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';

const _small = 'assets/demo/place_market.jpg';
const _large = 'assets/demo/place_cafe.jpg';
const _missing = 'assets/demo/missing.jpg';

Widget _host(List<Widget> photos) => MaterialApp(
  theme: AppTheme.light,
  home: Column(
    children: [
      for (final photo in photos)
        SizedBox(width: 100, height: 100, child: photo),
    ],
  ),
);

void main() {
  /// Lets pictures load, which the test clock cannot do.
  Future<void> load(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  setUp(
    () => imageCache
      ..clear()
      ..clearLiveImages(),
  );

  int visible(WidgetTester tester) => tester
      .widgetList<RawImage>(
        find.descendant(
          of: find.byKey(const Key('page')),
          matching: find.byType(RawImage),
        ),
      )
      .where((picture) => picture.image != null)
      .length;

  testWidgets('shows the small copy at once and the large one over it', (
    tester,
  ) async {
    const card = Photo(_small);
    await tester.pumpWidget(_host(const [card]));
    await load(tester);
    const page = Photo(_large, preview: _small, key: Key('page'));
    await tester.pumpWidget(_host(const [card, page]));
    expect(visible(tester), 1);
    await load(tester);
    await tester.pumpAndSettle();
    expect(visible(tester), 2);
    final fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(fade.opacity, 1);
  });

  testWidgets('never loads the small copy only for the wait', (tester) async {
    const page = Photo(_large, preview: _small, key: Key('page'));
    await tester.pumpWidget(_host(const [page]));
    expect(find.byType(Image), findsOneWidget);
    await load(tester);
    expect(visible(tester), 1);
  });

  testWidgets('keeps the small copy when the large one fails', (tester) async {
    var failures = 0;
    const card = Photo(_small);
    await tester.pumpWidget(_host(const [card]));
    await load(tester);
    await tester.pumpWidget(
      _host([
        card,
        Photo(
          _missing,
          preview: _small,
          onFailed: () => failures++,
          key: const Key('page'),
        ),
      ]),
    );
    await load(tester);
    expect(visible(tester), 1);
    expect(failures, 0);
  });

  testWidgets('reports a failure without a small copy', (tester) async {
    var failures = 0;
    await tester.pumpWidget(
      _host([Photo(_missing, onFailed: () => failures++)]),
    );
    await load(tester);
    expect(failures, greaterThan(0));
  });
}
