import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/links/map_app_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/safety_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/item/item_page.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';

import 'fake_item_repository.dart';

const _area = Area(code: 'bharatpur', name: 'Bharatpur', district: 'Chitwan');

final class _Links implements ExternalLinkOpener {
  final opened = <Uri>[];
  final checked = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }

  @override
  Future<bool> openChecked(Uri url) async {
    checked.add(url);
    return true;
  }
}

final class _Maps implements MapAppOpener {
  final opened = <String>[];
  bool works = true;

  @override
  Future<bool> open({
    required double latitude,
    required double longitude,
    required String name,
  }) async {
    opened.add('$name $latitude,$longitude');
    return works;
  }
}

void main() {
  // 10:00 on Sunday 27 December in Nepal.
  final now = DateTime.utc(2026, 12, 27, 4, 15);
  late _Links links;
  late _Maps maps;
  late int closed;
  late int profilesAsked;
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
    links = _Links();
    maps = _Maps();
    closed = 0;
    profilesAsked = 0;
    sessionsEnded = 0;
  });

  PhotoLinks photo() => PhotoLinks(
    small: 'assets/demo/cafe.jpg',
    large: 'assets/demo/cafe.jpg',
    expiresAt: now.add(const Duration(hours: 1)),
  );

  CommunityDetails community({String description = 'We bake.'}) =>
      CommunityDetails(
        item: const Community(
          id: 'bakers',
          name: 'Sunday bakers',
          category: Choice(code: 'food', name: 'Food'),
          members: 3,
        ),
        description: description,
        rules: '',
        joining: JoiningRule.open,
        isActive: true,
        isOwn: false,
      );

  PersonDetails person({
    ContactState contact = ContactState.none,
    String? requestId,
  }) => PersonDetails(
    item: const Person(
      id: 'riya',
      displayName: 'Riya',
      area: _area,
      sameArea: true,
      sharedInterests: ['Coffee'],
    ),
    bio: 'Knows every café.',
    interests: const ['Coffee', 'Books'],
    languages: const ['Nepali'],
    contact: contact,
    requestId: requestId,
  );

  PlaceDetails place({PhotoLinks? cover, bool osm = true}) => PlaceDetails(
    item: Place(
      id: 'cafe',
      name: 'Riverside Café',
      category: const Choice(code: 'cafe', name: 'Cafés'),
      area: _area,
      cover: cover,
    ),
    latitude: 27.5,
    longitude: 84.5,
    openingHours: 'Mo-Fr 09:00-17:00',
    facilities: const [PlaceFacility.toilets, PlaceFacility.wifi],
    coverCredit: (text: 'Photo: Maya, CC BY', url: Uri.https('photos.test')),
    creditsOpenStreetMap: osm,
  );

  OpportunityDetails opportunity({ApplicationStatus? application}) =>
      OpportunityDetails(
        item: const Opportunity(
          id: 'reading',
          title: 'Reading club',
          category: Choice(code: 'volunteering', name: 'Volunteering'),
          publisherName: 'Priya',
        ),
        description: 'Read with children.',
        skills: const [],
        workArrangement: WorkArrangement.inPerson,
        area: _area,
        isOpen: true,
        isOwn: false,
        application: application,
        applicationId: application == null ? null : 'application-1',
      );

  Future<void> show(
    WidgetTester tester, {
    required ItemRef item,
    required ItemRepository items,
    required SafetyRepository safety,
    DiscoveryItem? preview,
    ThemeData? theme,
    double textScale = 1,
    Size size = const Size(390, 844),
    bool wait = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          externalLinkOpenerProvider.overrideWithValue(links),
          mapAppOpenerProvider.overrideWithValue(maps),
          itemRepositoryProvider.overrideWithValue(items),
          safetyRepositoryProvider.overrideWithValue(safety),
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
          home: ItemPage(
            itemRef: item,
            preview: preview,
            onClose: () => closed++,
            onFinishProfile: () => profilesAsked++,
            onSessionEnded: () => sessionsEnded++,
          ),
        ),
      ),
    );
    if (wait) await tester.pumpAndSettle();
  }

  Future<FakeItemRepository> open(
    WidgetTester tester,
    ItemDetails details, {
    void Function(FakeItemRepository)? prepare,
  }) async {
    final fake = FakeItemRepository(details);
    prepare?.call(fake);
    await show(
      tester,
      item: ItemRef.of(details.item),
      items: fake,
      safety: fake,
    );
    return fake;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  group('People', () {
    testWidgets('a request can be sent and taken back', (tester) async {
      final fake = await open(
        tester,
        person(),
        prepare: (fake) => fake.next = person(
          contact: ContactState.requestSent,
          requestId: 'request-1',
        ),
      );
      expect(find.bySemanticsLabel('Save'), findsNothing);
      await tap(tester, 'Connect');
      await tap(tester, 'Request sent');
      await tap(tester, 'Take it back');
      expect(fake.changes, ['connect riya', 'cancel request-1']);
    });

    testWidgets('a received request is answered here', (tester) async {
      final fake = await open(
        tester,
        person(contact: ContactState.requestReceived, requestId: 'request-1'),
        prepare: (fake) => fake.next = person(contact: ContactState.connected),
      );
      await tap(tester, 'Answer request');
      await tap(tester, 'Accept');
      expect(fake.changes, ['accept request-1']);
      expect(find.text('You\'re connected'), findsOneWidget);
    });

    testWidgets('blocking asks first, then closes the page', (tester) async {
      final fake = await open(tester, person());
      await menu(tester, 'Report or block');
      await tap(tester, 'Block');
      expect(find.text('Block Riya?'), findsOneWidget);
      expect(fake.changes, isEmpty);
      await tap(tester, 'Block');
      expect(fake.changes, ['block riya']);
      expect(closed, 1);
    });
  });

  group('Reporting', () {
    testWidgets('sends the reason', (tester) async {
      final fake = await open(tester, person());
      await menu(tester, 'Report or block');
      await tap(tester, 'Report');
      await tap(tester, 'Harassment');
      expect(fake.changes, ['report person riya: harassment']);
      expect(find.text('Report sent. Thank you.'), findsOneWidget);
    });

    testWidgets('says whom to call before a critical one', (tester) async {
      final fake = await open(tester, community());
      await menu(tester, 'Report');
      expect(find.text('Block'), findsNothing);
      await tap(tester, 'Report');
      await tester.ensureVisible(find.text('Child abuse'));
      await tap(tester, 'Child abuse');
      expect(find.textContaining('1098'), findsOneWidget);
      expect(fake.changes, isEmpty);
      await tap(tester, 'Send report');
      expect(fake.changes, ['report community bakers: child_abuse']);
    });
  });

  group('Places', () {
    testWidgets('credit the photo and OpenStreetMap', (tester) async {
      await open(tester, place(cover: photo()));
      expect(find.byType(PlacePicture), findsNothing);
      expect(find.text('Café · Bharatpur'), findsOneWidget);
      expect(find.text('Monday to Friday, 9:00 AM to 5:00 PM'), findsOneWidget);
      expect(find.text('Toilets, Wi-Fi'), findsOneWidget);
      await tap(tester, 'Photo: Maya, CC BY');
      expect(links.checked, [Uri.https('photos.test')]);
      await tap(tester, '© OpenStreetMap contributors');
      expect(links.opened, [openStreetMapCopyright]);
    });

    testWidgets('have no photo credit without a photo', (tester) async {
      await open(tester, place(osm: false));
      expect(find.text('Photo: Maya, CC BY'), findsNothing);
      expect(find.text('© OpenStreetMap contributors'), findsNothing);
      expect(find.byType(PlacePicture), findsOneWidget);
    });

    testWidgets('open in the phone\'s map app', (tester) async {
      await open(tester, place());
      await tap(tester, 'Directions');
      expect(maps.opened, ['Riverside Café 27.5,84.5']);
      maps.works = false;
      await tap(tester, 'Directions');
      expect(find.textContaining('Couldn\'t open a map app'), findsOneWidget);
    });
  });

  group('Applying', () {
    testWidgets('needs an introduction', (tester) async {
      final fake = await open(
        tester,
        opportunity(),
        prepare: (fake) =>
            fake.next = opportunity(application: ApplicationStatus.pending),
      );
      await tap(tester, 'Apply');
      await tap(tester, 'Apply');
      expect(fake.changes, isEmpty);
      await tester.enterText(find.byType(TextField), '  I love reading ');
      await tester.pump();
      await tap(tester, 'Apply');
      expect(fake.changes, ['apply reading: I love reading']);
      expect(find.text('Application sent'), findsOneWidget);
    });

    testWidgets('keeps the words when they are refused', (tester) async {
      await open(
        tester,
        opportunity(),
        prepare: (fake) => fake.changeFailure = const AppException(
          AppFailure.validation,
          code: 'text_not_allowed',
        ),
      );
      await tap(tester, 'Apply');
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pump();
      await tap(tester, 'Apply');
      expect(find.text('Hello'), findsOneWidget);
      expect(find.textContaining('Some words can\'t be used'), findsOneWidget);
    });
  });

  testWidgets('the bookmark turns over, and back when it fails', (
    tester,
  ) async {
    final fake = await open(tester, community());
    await menu(tester, 'Save');
    expect(fake.changes, ['save']);
    expect(find.bySemanticsLabel('Saved. Remove'), findsOneWidget);
    fake.changeFailure = const AppException(AppFailure.timeout);
    await menu(tester, 'Saved. Remove');
    expect(find.bySemanticsLabel('Saved. Remove'), findsOneWidget);
  });

  testWidgets('something that is gone says so without a reason', (
    tester,
  ) async {
    await open(
      tester,
      community(),
      prepare: (fake) =>
          fake.detailsFailure = const AppException(AppFailure.notFound),
    );
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await menu(tester, 'Close');
    expect(closed, 1);
  });

  testWidgets('loading again after a lost connection works', (tester) async {
    final fake = await open(
      tester,
      community(),
      prepare: (fake) => fake.detailsFailure = const AppException(
        AppFailure.networkUnavailable,
      ),
    );
    fake.detailsFailure = null;
    await tap(tester, 'Try again');
    expect(find.text('Sunday bakers'), findsOneWidget);
  });

  testWidgets('the tapped card is shown while the page loads', (tester) async {
    final demo = DemoDiscoveryRepository(clock: () => now);
    final items = DemoItemRepository(demo);
    const item = ItemRef(ItemType.community, 'bakers');
    final preview = demo.find(item);
    await show(
      tester,
      item: item,
      items: items,
      safety: items,
      preview: preview,
      wait: false,
    );
    expect(find.text((preview! as Community).name), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Join'), findsOneWidget);
  });

  testWidgets('a long text scrolls and the button stays', (tester) async {
    await open(tester, community(description: 'Bring water. ' * 150));
    expect(find.text('Join').hitTestable(), findsOneWidget);
  });

  testWidgets('every page fits a small phone with large text', (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final item in const [
        ItemRef(ItemType.person, 'riya'),
        ItemRef(ItemType.community, 'bakers'),
        ItemRef(ItemType.place, 'riverside'),
        ItemRef(ItemType.opportunity, 'guitar'),
      ]) {
        final demo = DemoDiscoveryRepository(clock: () => now);
        final items = DemoItemRepository(demo);
        await tester.pumpWidget(const SizedBox());
        await show(
          tester,
          item: item,
          items: items,
          safety: items,
          theme: theme,
          textScale: 1.6,
          size: const Size(320, 568),
        );
        expect(tester.takeException(), isNull, reason: '$theme ${item.id}');
        expect(find.bySemanticsLabel('Close'), findsOneWidget);
      }
    }
  });

  test('joining in the demo shows on the home page', () async {
    final demo = DemoDiscoveryRepository(
      clock: () => now,
      delay: Duration.zero,
    );
    final items = DemoItemRepository(demo);
    await items.join(const ItemRef(ItemType.activity, 'spice'));
    expect((await demo.ownPlans()).map((plan) => plan.id), contains('spice'));
    await items.block('riya');
    final people = (await demo.home()).people;
    expect(people?.map((person) => person.id), isNot(contains('riya')));
  });
}
