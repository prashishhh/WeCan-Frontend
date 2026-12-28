import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_saved_repository.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';
import 'package:we_can/features/discovery/domain/saved_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/saved/saved_page.dart';

import 'fake_item_repository.dart';
import 'page_harness.dart';

final class _FakeSaved implements SavedRepository {
  List<SavedItem> items = [];
  AppException? failure;

  /// The kind of each call.
  final asked = <ItemType?>[];

  @override
  Future<ListPage<SavedItem>> saved({ItemType? type, String? cursor}) async {
    asked.add(type);
    if (failure case final failure?) throw failure;
    return ListPage([
      for (final item in items)
        if (type == null || item.ref.type == type) item,
    ]);
  }
}

void main() {
  late _FakeSaved saved;
  late FakeItemRepository items;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  const park = SavedItem(
    ref: ItemRef(ItemType.place, 'park'),
    title: 'City Park',
    areaName: 'Bharatpur',
    category: Choice(code: 'park', name: 'Parks and gardens'),
  );
  final hike = SavedItem(
    ref: const ItemRef(ItemType.event, 'hike'),
    title: 'Sunrise hike',
    startsAt: harnessNow.add(const Duration(days: 1)),
  );
  const gone = SavedItem.gone(ItemRef(ItemType.activity, 'gone'));

  setUpAll(loadFonts);

  setUp(() async {
    final demo = DemoDiscoveryRepository(
      clock: () => harnessNow,
      delay: Duration.zero,
    );
    saved = _FakeSaved();
    items = FakeItemRepository(
      (await DemoItemRepository(demo)
              .page(const ItemRef(ItemType.place, 'city-park')))
          .details,
    );
    opened = [];
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester, {
    SavedRepository? from,
    ({String name, bool isDark, double scale, Size size})? look,
  }) => showPage(
    tester,
    SavedPage(
      onOpen: opened.add,
      onBack: () {},
      onSessionEnded: () => sessionsEnded++,
    ),
    overrides: [
      savedRepositoryProvider.overrideWithValue(from ?? saved),
      itemRepositoryProvider.overrideWithValue(items),
    ],
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
  );

  testWidgets('opens what is tapped', (tester) async {
    saved.items = [hike, park];
    await show(tester);
    await tester.tap(find.text('City Park'));
    expect((opened.single as RefDestination).ref, park.ref);
  });

  testWidgets('shows one kind alone', (tester) async {
    saved.items = [hike, park];
    await show(tester);
    await tester.ensureVisible(find.text('Places'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Places'));
    await tester.pumpAndSettle();
    expect(find.text('Sunrise hike'), findsNothing);
    expect(find.text('City Park'), findsOneWidget);
    expect(saved.asked, [null, ItemType.place]);

    await tester.ensureVisible(find.text('Activities'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activities'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved of this kind.'), findsOneWidget);
  });

  testWidgets('shows the category and host of an activity', (tester) async {
    saved.items = [
      SavedItem(
        ref: const ItemRef(ItemType.activity, 'game'),
        title: 'Badminton doubles',
        startsAt: harnessNow.add(const Duration(days: 1)),
        areaName: 'Bharatpur',
        category: const Choice(code: 'sports', name: 'Sports'),
        // Someone who does not appear in People has no photo.
        host: (userId: 'u1', name: 'Bikash', photo: null),
      ),
    ];
    await show(tester);
    expect(find.text('Sports · Bikash · Bharatpur'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('names the kind where a category is missing', (tester) async {
    saved.items = const [
      SavedItem(ref: ItemRef(ItemType.place, 'x'), title: 'Old Library'),
    ];
    await show(tester);
    expect(find.text('Place'), findsOneWidget);
    expect(find.text('Old Library'), findsOneWidget);
  });

  testWidgets('says plainly when nothing is saved', (tester) async {
    await show(tester);
    expect(find.textContaining('Nothing saved yet.'), findsOneWidget);
    expect(find.text('Places'), findsNothing);
  });

  group('what is gone', () {
    testWidgets('can only be removed', (tester) async {
      saved.items = [gone, park];
      await show(tester);
      await tester.tap(find.text('No longer available'));
      expect(opened, isEmpty);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(items.changes, ['unsave']);
      expect(find.text('No longer available'), findsNothing);
      expect(find.text('City Park'), findsOneWidget);
    });

    testWidgets('comes back when removing it fails', (tester) async {
      saved.items = [gone];
      items.changeFailure = const AppException(AppFailure.networkUnavailable);
      await show(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('No longer available'), findsOneWidget);
      expect(items.changes, ['unsave']);
    });
  });

  testWidgets('offers to try again', (tester) async {
    saved.failure = const AppException(AppFailure.networkUnavailable);
    await show(tester);
    expect(find.text("You're offline"), findsOneWidget);
    saved
      ..failure = null
      ..items = [park];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('City Park'), findsOneWidget);
  });

  testWidgets('tells when the session ended', (tester) async {
    saved.failure = const AppException(AppFailure.unauthorized);
    await show(tester);
    expect(sessionsEnded, 1);
  });

  for (final look in looks) {
    testWidgets('fits ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      final demo = DemoDiscoveryRepository(
        clock: () => harnessNow,
        delay: Duration.zero,
      );
      await show(tester, from: DemoSavedRepository(demo), look: look);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  }
}
