import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_search_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/search_repository.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/search/search_list_page.dart';
import 'package:we_can/features/discovery/presentation/search/search_page.dart';

import 'fake_discovery_repository.dart';
import 'fake_list_repository.dart';
import 'page_harness.dart';

const _bharatpur = Area(
  code: 'bharatpur',
  name: 'Bharatpur',
  district: 'Chitwan',
);
const _nothing = SearchResults(
  activities: [],
  events: [],
  communities: [],
  places: [],
  opportunities: null,
);

final class _FakeSearch implements SearchRepository {
  SearchResults answer = _nothing;
  AppException? failure;
  final asked = <(String, String?)>[];

  @override
  Future<SearchResults> search(String text, {Area? area}) async {
    asked.add((text, area?.code));
    if (failure case final failure?) throw failure;
    return answer;
  }
}

void main() {
  late _FakeSearch search;
  late FakeListRepository lists;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  SearchResults places(int count) => SearchResults(
    activities: const [],
    events: const [],
    communities: const [],
    places: [
      for (var i = 0; i < count; i++)
        Place(
          id: 'p$i',
          name: 'Cafe $i',
          category: const Choice(code: 'cafe', name: 'Cafés'),
          area: _bharatpur,
        ),
    ],
    opportunities: null,
  );

  setUpAll(loadFonts);

  setUp(() {
    search = _FakeSearch();
    lists = FakeListRepository()
      ..choices = const [
        Choice(code: 'cafe', name: 'Cafés'),
        Choice(code: 'park', name: 'Parks and gardens'),
      ];
    opened = [];
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester, {
    SearchRepository? from,
    Widget? page,
    ({String name, bool isDark, double scale, Size size})? look,
  }) => showPage(
    tester,
    page ??
        SearchPage(
          onOpen: opened.add,
          onBack: () {},
          onSessionEnded: () => sessionsEnded++,
        ),
    overrides: [
      searchRepositoryProvider.overrideWithValue(from ?? search),
      listRepositoryProvider.overrideWithValue(lists),
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: _bharatpur)),
      ),
    ],
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
  }

  test('only text the backend accepts is sent', () {
    bool can(String text) => SearchRepository.canSearch(text);
    expect(can('co'), isTrue);
    expect(can('c'), isFalse);
    expect(can('1 2 3'), isFalse);
    // A consonant with its vowel sign counts as two letters.
    expect(can('खे'), isTrue);
    expect(can('a\tb'), isFalse);
    expect(can('a' * 100), isTrue);
    expect(can('a' * 101), isFalse);
  });

  testWidgets('asks once, after a pause, in the area of the home page', (
    tester,
  ) async {
    search.answer = places(1);
    await show(tester);
    for (final text in ['c', 'ca', 'caf']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(search.asked, isEmpty);
    await type(tester, 'cafe ');
    expect(search.asked, [('cafe', 'bharatpur')]);
    expect(find.text('Cafe 0'), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    // Nothing more than what is shown.
    expect(find.text('See all'), findsNothing);
  });

  testWidgets('shows three of a kind and leads to all of them', (tester) async {
    search.answer = places(6);
    await show(tester);
    await type(tester, 'cafe');
    expect(find.text('Cafe 2'), findsOneWidget);
    expect(find.text('Cafe 3'), findsNothing);
    await tester.tap(find.text('Cafe 0'));
    await tester.tap(find.text('See all'));
    expect((opened.first as ItemDestination).item.id, 'p0');
    final all = opened.last as SearchListDestination;
    expect(
      (all.section, all.text, all.area?.code),
      (HomeSection.places, 'cafe', 'bharatpur'),
    );
  });

  testWidgets('offers words to start from, which can be cleared', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Cafés'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(search.asked, [('Cafés', 'bharatpur')]);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Parks and gardens'), findsOneWidget);
  });

  testWidgets('looks in all of Nepal when nothing is near', (tester) async {
    await show(tester);
    await type(tester, 'kayak');
    expect(find.text('Nothing found for “kayak”'), findsOneWidget);
    await tester.tap(find.text('Search all of Nepal'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(search.asked.last, ('kayak', null));
    expect(find.text('Search all of Nepal'), findsNothing);
  });

  testWidgets('offers to try again', (tester) async {
    search.failure = const AppException(AppFailure.networkUnavailable);
    await show(tester);
    await type(tester, 'cafe');
    expect(find.text("You're offline"), findsOneWidget);
    search
      ..failure = null
      ..answer = places(1);
    await tester.tap(find.text('Try again'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Cafe 0'), findsOneWidget);
  });

  testWidgets('tells when the session ended', (tester) async {
    search.failure = const AppException(AppFailure.unauthorized);
    await show(tester);
    await type(tester, 'cafe');
    expect(sessionsEnded, 1);
  });

  testWidgets('the whole list keeps the text and the area', (tester) async {
    lists.items = places(2).places!;
    await show(
      tester,
      page: SearchListPage(
        search: const SearchListDestination(
          HomeSection.places,
          text: 'cafe',
          area: _bharatpur,
        ),
        onOpen: opened.add,
        onBack: () {},
        onSessionEnded: () {},
      ),
    );
    expect(lists.texts, ['cafe']);
    expect(lists.asked, [(_bharatpur, null)]);
    expect(find.text('Cafe 1'), findsOneWidget);
  });

  for (final look in looks) {
    testWidgets('fits ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      final demo = DemoDiscoveryRepository(
        clock: () => harnessNow,
        delay: Duration.zero,
      );
      await show(tester, from: DemoSearchRepository(demo), look: look);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await type(tester, 'co');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await type(tester, 'zzz');
      expect(find.text('Search all of Nepal'), findsOneWidget);
      semantics.dispose();
    });
  }
}
