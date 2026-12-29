import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/data/plan_days_range.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_page.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';

import 'fake_discovery_repository.dart';
import 'fake_list_repository.dart';

const _bharatpur = Area(
  code: 'bharatpur',
  name: 'Bharatpur',
  district: 'Chitwan',
);
const _pokhara = Area(code: 'pokhara', name: 'Pokhara', district: 'Kaski');

final class _Links implements ExternalLinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }

  @override
  Future<bool> openChecked(Uri url) => open(url);
}

void main() {
  // 10:00 on Sunday 27 December in Nepal.
  final now = DateTime.utc(2026, 12, 27, 4, 15);
  late FakeDiscoveryRepository discovery;
  late FakeListRepository lists;
  late _Links links;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  setUpAll(() async {
    // Real letters, so overflow checks mean something.
    for (final (family, file) in [
      ('Inter', 'assets/fonts/Inter.ttf'),
      ('Inter Tight', 'assets/fonts/InterTight.ttf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(file))).load();
    }
  });

  setUp(() {
    discovery = FakeDiscoveryRepository(const DiscoveryHome(area: _bharatpur));
    lists = FakeListRepository();
    links = _Links();
    opened = [];
    sessionsEnded = 0;
  });

  List<Place> places(int count) => [
    for (var i = 0; i < count; i++)
      Place(
        id: 'p$i',
        name: 'Place $i',
        category: const Choice(code: 'park', name: 'Parks and gardens'),
        area: _bharatpur,
      ),
  ];

  const bakers = Community(
    id: 'bakers',
    name: 'Home Bakers',
    category: Choice(code: 'food', name: 'Food'),
    members: 64,
  );

  Future<void> show(
    WidgetTester tester,
    HomeSection section, {
    ListRepository? from,
    ThemeData? theme,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          discoveryRepositoryProvider.overrideWithValue(discovery),
          listRepositoryProvider.overrideWithValue(from ?? lists),
          externalLinkOpenerProvider.overrideWithValue(links),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: ItemListPage(
            section: section,
            onOpen: opened.add,
            onBack: () {},
            onSessionEnded: () => sessionsEnded++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toTheEnd(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -9000));
    await tester.pumpAndSettle();
  }

  group('a long list', () {
    testWidgets('loads 20 at a time and builds only what is near', (
      tester,
    ) async {
      lists.items = places(45);
      await show(tester, HomeSection.places);
      expect(lists.asked, [(_bharatpur, null)]);
      expect(tester.widgetList(find.byType(PictureEntry)).length, lessThan(20));

      for (var i = 0; i < 4; i++) {
        await toTheEnd(tester);
      }
      expect(find.text('Place 44'), findsOneWidget);
      expect(lists.asked, [
        (_bharatpur, null),
        (_bharatpur, '20'),
        (_bharatpur, '40'),
      ]);
    });

    testWidgets('asks again for a page only when told to', (tester) async {
      lists
        ..items = places(30)
        ..moreFailure = const AppException(AppFailure.networkUnavailable);
      await show(tester, HomeSection.places);
      await toTheEnd(tester);
      await toTheEnd(tester);
      expect(lists.asked, hasLength(2));

      lists.moreFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await toTheEnd(tester);
      expect(find.text('Place 29'), findsOneWidget);
    });

    testWidgets('opens what is tapped', (tester) async {
      lists.items = places(2);
      await show(tester, HomeSection.places);
      await tester.tap(find.text('Place 1'));
      expect((opened.single as ItemDestination).item.id, 'p1');
    });
  });

  group('places', () {
    testWidgets('credit OpenStreetMap, also below a short list', (
      tester,
    ) async {
      lists.items = places(3);
      await show(tester, HomeSection.places);
      await tester.tap(find.text('© OpenStreetMap contributors'));
      expect(links.opened, [openStreetMapCopyright]);
    });

    testWidgets('no other list has that credit', (tester) async {
      lists.items = [bakers];
      await show(tester, HomeSection.communities);
      expect(find.text('© OpenStreetMap contributors'), findsNothing);
    });
  });

  group("the person's own", () {
    const kitchen = Opportunity(
      id: 'kitchen',
      title: 'Kitchen helper',
      category: Choice(code: 'volunteering', name: 'Volunteering'),
      publisherName: 'Warm Meals',
    );
    const guide = Opportunity(
      id: 'guide',
      title: 'Museum guide',
      category: Choice(code: 'volunteering', name: 'Volunteering'),
      publisherName: 'City Museum',
    );
    const applied = OwnEntry(
      ref: ItemRef(ItemType.opportunity, 'guide'),
      title: 'Museum guide',
      standing: OwnStanding.applied,
    );

    testWidgets('applications come first and only once', (tester) async {
      lists
        ..items = [kitchen, guide]
        ..entries = [applied];
      await show(tester, HomeSection.opportunities);
      expect(find.text('Museum guide'), findsOneWidget);
      expect(find.text('Application sent'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Museum guide')).dy,
        lessThan(tester.getTopLeft(find.text('Kitchen helper')).dy),
      );
      await tester.tap(find.text('Museum guide'));
      expect((opened.single as OwnEntryDestination).entry, applied);
    });

    testWidgets('can be shown alone, wherever they are', (tester) async {
      lists
        ..items = [kitchen]
        ..entries = [applied];
      await show(tester, HomeSection.opportunities);
      await tester.tap(find.text('You applied'));
      await tester.pumpAndSettle();
      expect(find.text('Museum guide'), findsOneWidget);
      expect(find.text('Kitchen helper'), findsNothing);
      expect(lists.asked, hasLength(1));
    });

    testWidgets('that cannot be read leave the list as it is', (tester) async {
      lists
        ..items = [kitchen]
        ..ownFailure = const AppException(AppFailure.server);
      await show(tester, HomeSection.opportunities);
      expect(find.text('Kitchen helper'), findsOneWidget);
      expect(find.text('You applied'), findsNothing);
    });
  });

  group('a filter', () {
    testWidgets('of one category asks the server', (tester) async {
      lists
        ..items = places(1)
        ..choices = const [Choice(code: 'cafe', name: 'Cafés')];
      await show(tester, HomeSection.places);
      lists.items = [];
      await tester.tap(find.text('Cafés'));
      await tester.pumpAndSettle();
      expect(lists.filters.last, ('cafe', PlanDays.any));
      expect(find.text('Place 0'), findsNothing);
      expect(find.text('Nothing fits this filter.'), findsOneWidget);

      lists.items = places(1);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('Place 0'), findsOneWidget);
    });

    testWidgets('that fails never shows the list before it', (tester) async {
      lists
        ..items = places(1)
        ..choices = const [Choice(code: 'cafe', name: 'Cafés')];
      await show(tester, HomeSection.places);
      lists.failure = const AppException(AppFailure.networkUnavailable);
      await tester.tap(find.text('Cafés'));
      await tester.pumpAndSettle();
      expect(find.text('Place 0'), findsNothing);
      expect(find.text("You're offline"), findsOneWidget);
      // The way back stays on the page.
      expect(find.text('All'), findsOneWidget);
    });

    testWidgets('of days belongs to plans', (tester) async {
      await show(tester, HomeSection.events);
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      expect(lists.filters.last, (null, PlanDays.tomorrow));
    });

    test('of days begins and ends at midnight in Nepal', () {
      expect(PlanDays.any.rangeAt(now), isNull);
      expect(PlanDays.today.rangeAt(now), (
        DateTime.utc(2026, 12, 26, 18, 15),
        DateTime.utc(2026, 12, 27, 18, 15),
      ));
      expect(
        PlanDays.thisWeek.rangeAt(now)!.$2,
        DateTime.utc(2027, 1, 2, 18, 15),
      );
    });
  });

  group('plans', () {
    testWidgets('stand under their day, which is said once', (tester) async {
      Event event(String id, DateTime startsAt) =>
          Event(id: id, title: id, startsAt: startsAt);
      lists.items = [
        event('Breakfast', now),
        event('Dinner', now.add(const Duration(hours: 9))),
        event('Lunch', now.add(const Duration(days: 9))),
      ];
      await show(tester, HomeSection.events);
      expect(find.textContaining('27 December'), findsOneWidget);
      expect(find.textContaining('5 January'), findsOneWidget);
      expect(find.text('10:00 AM'), findsNWidgets(2));
    });
  });

  testWidgets('a photo that does not load leaves the drawing', (tester) async {
    lists.items = [
      Place(
        id: 'p',
        name: 'City Park',
        category: const Choice(code: 'park', name: 'Parks and gardens'),
        area: _bharatpur,
        cover: PhotoLinks(
          small: 'assets/demo/missing.jpg',
          large: 'assets/demo/missing.jpg',
          expiresAt: now.add(const Duration(hours: 1)),
        ),
      ),
    ];
    await show(tester, HomeSection.places);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PhotoEntry), findsNothing);
    expect(find.byType(PictureEntry), findsOneWidget);
  });

  group('the area', () {
    testWidgets('can be changed, which loads its list', (tester) async {
      lists.items = places(1);
      discovery.areas = [_pokhara];
      await show(tester, HomeSection.places);
      discovery.answer = const DiscoveryHome(area: _pokhara);
      await tester.tap(find.bySemanticsLabel('Area: Bharatpur. Change'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'pok');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await tester.tap(find.textContaining('Pokhara').last);
      await tester.pumpAndSettle();
      expect(lists.asked.last, (_pokhara, null));
      expect(find.text('in Pokhara'), findsOneWidget);
    });

    testWidgets('may be all of Nepal', (tester) async {
      discovery.answer = const DiscoveryHome(area: null);
      await show(tester, HomeSection.events);
      expect(lists.asked, [(null, null)]);
      expect(find.text('in all of Nepal'), findsOneWidget);
      expect(find.text('No events here yet.'), findsOneWidget);
    });
  });

  group('failures', () {
    testWidgets('offline, then works again', (tester) async {
      lists
        ..items = places(1)
        ..failure = const AppException(AppFailure.networkUnavailable);
      await show(tester, HomeSection.places);
      expect(find.text("You're offline"), findsOneWidget);
      lists.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Place 0'), findsOneWidget);
    });

    testWidgets('of the home page can be retried from here', (tester) async {
      lists.items = places(1);
      discovery.homeFailure = const AppException(AppFailure.timeout);
      await show(tester, HomeSection.places);
      expect(find.text("You're offline"), findsOneWidget);
      discovery.homeFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Place 0'), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the list', (tester) async {
      lists.items = places(3);
      await show(tester, HomeSection.places);
      lists.failure = const AppException(AppFailure.server);
      await tester.fling(find.text('Place 0'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Place 0'), findsOneWidget);
      expect(find.textContaining("Couldn't refresh"), findsOneWidget);
    });

    testWidgets('an ended session leaves the page', (tester) async {
      lists.failure = const AppException(AppFailure.unauthorized);
      await show(tester, HomeSection.places);
      expect(sessionsEnded, 1);
    });
  });

  group('every list', () {
    for (final (name, theme, scale, size) in [
      ('in the light', AppTheme.light, 1.0, const Size(390, 844)),
      (
        'in the dark on a small phone',
        AppTheme.dark,
        1.0,
        const Size(320, 568),
      ),
      ('in very large text', AppTheme.light, 3.0, const Size(320, 640)),
    ]) {
      testWidgets(name, (tester) async {
        final semantics = tester.ensureSemantics();
        final demo = DemoListRepository(
          DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
        );
        for (final section in HomeSection.values) {
          await show(
            tester,
            section,
            from: demo,
            theme: theme,
            textScale: scale,
            size: size,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is PhotoEntry ||
                  widget is PictureEntry ||
                  widget is TitleEntry,
              skipOffstage: false,
            ),
            findsWidgets,
            reason: section.name,
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await tester.pumpWidget(const SizedBox());
        }
        semantics.dispose();
      });
    }
  });

  test('the demo has a second page of places, and hides other areas', () async {
    final demo = DemoListRepository(
      DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
    );
    final first = await demo.browse(ItemType.place, area: _bharatpur);
    expect(first.items, hasLength(ListPage.size));
    final second = await demo.browse(
      ItemType.place,
      area: _bharatpur,
      cursor: first.nextCursor,
    );
    expect(second.items, isNotEmpty);
    expect(second.nextCursor, isNull);
    final elsewhere = await demo.browse(ItemType.place, area: _pokhara);
    expect(elsewhere.items.single.id, 'sarangkot');
    expect((await demo.browse(ItemType.event, area: _pokhara)).items, isEmpty);
  });
}
