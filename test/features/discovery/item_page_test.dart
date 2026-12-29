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
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/safety_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/item/item_page.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';

import 'fake_item_repository.dart';
import 'fake_plan_maker.dart';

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
  late FakePlanMaker maker;
  late FakePlanFormStore store;
  late int edited;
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
    maker = FakePlanMaker();
    store = FakePlanFormStore();
    edited = 0;
    closed = 0;
    profilesAsked = 0;
    sessionsEnded = 0;
  });

  PhotoLinks photo() => PhotoLinks(
    small: 'assets/demo/cafe.jpg',
    large: 'assets/demo/cafe.jpg',
    expiresAt: now.add(const Duration(hours: 1)),
  );

  ActivityDetails activity({
    PlanRole? role,
    JoiningRule joining = JoiningRule.open,
    String? meetingPlace,
    String description = 'A slow hour.',
    PlanStatus status = PlanStatus.published,
  }) => ActivityDetails(
    item: Activity(
      id: 'walk',
      title: 'Market walk',
      startsAt: now.add(const Duration(hours: 6)),
      hostName: 'Asha',
      capacity: 6,
      going: 4,
    ),
    area: _area,
    description: description,
    joining: joining,
    status: status,
    hasMeetingPlace: true,
    role: role,
    meetingPlace: meetingPlace,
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
          planMakerProvider.overrideWithValue(maker),
          planFormStoreProvider.overrideWithValue(store),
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
            onEditPlan: () => edited++,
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

  group('Taking part', () {
    testWidgets('joining shows the place to meet', (tester) async {
      final fake = await open(
        tester,
        activity(),
        prepare: (fake) => fake.next = activity(
          role: PlanRole.accepted,
          meetingPlace: 'North Gate',
        ),
      );
      expect(find.text('Hosted by Asha. 2 seats left'), findsOneWidget);
      expect(find.textContaining('once you\'re in'), findsOneWidget);

      await tap(tester, 'Join');
      expect(fake.changes, ['join walk']);
      expect(find.text('You\'re in'), findsOneWidget);
      expect(find.text('North Gate'), findsOneWidget);
    });

    testWidgets('leaving asks first', (tester) async {
      final fake = await open(
        tester,
        activity(role: PlanRole.accepted),
        prepare: (fake) => fake.next = activity(),
      );
      await tap(tester, 'You\'re in');
      await tap(tester, 'Not now');
      expect(fake.changes, isEmpty);
      await tap(tester, 'You\'re in');
      await tap(tester, 'Leave');
      expect(fake.changes, ['leave walk']);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('asking to join can be taken back', (tester) async {
      final fake = await open(
        tester,
        activity(joining: JoiningRule.approval),
        prepare: (fake) => fake.next = activity(role: PlanRole.pending),
      );
      await tap(tester, 'Ask to join');
      await tap(tester, 'Request sent');
      await tap(tester, 'Take it back');
      expect(fake.changes, ['join walk', 'leave walk']);
    });

    testWidgets('an unfinished profile leads to finishing it', (tester) async {
      await open(
        tester,
        activity(),
        prepare: (fake) => fake.changeFailure = const AppException(
          AppFailure.validation,
          code: 'profile_incomplete',
        ),
      );
      await tap(tester, 'Join');
      expect(find.text('Finish your profile first'), findsOneWidget);
      await tap(tester, 'Finish profile');
      expect(profilesAsked, 1);
    });

    testWidgets('a seat that just went loads the page again', (tester) async {
      final fake = await open(
        tester,
        activity(),
        prepare: (fake) => fake.changeFailure = const AppException(
          AppFailure.validation,
          code: 'activity_full',
        ),
      );
      await tap(tester, 'Join');
      expect(fake.loads, 2);
      expect(find.textContaining('Something changed here'), findsOneWidget);
    });

    testWidgets('being offline keeps the page and its button', (tester) async {
      await open(
        tester,
        activity(),
        prepare: (fake) => fake.changeFailure = const AppException(
          AppFailure.networkUnavailable,
        ),
      );
      await tap(tester, 'Join');
      expect(find.textContaining('You\'re offline'), findsOneWidget);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('an ended session leaves the page', (tester) async {
      await open(
        tester,
        activity(),
        prepare: (fake) =>
            fake.changeFailure = const AppException(AppFailure.unauthorized),
      );
      await tap(tester, 'Join');
      expect(sessionsEnded, 1);
    });

    testWidgets('own things have no button and no report', (tester) async {
      await open(tester, activity(role: PlanRole.host));
      expect(find.text('Hosted by you. 4 people are in'), findsOneWidget);
      expect(find.text('Join'), findsNothing);
      expect(find.bySemanticsLabel('Report'), findsNothing);
    });
  });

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
      final fake = await open(tester, activity());
      await menu(tester, 'Report');
      expect(find.text('Block'), findsNothing);
      await tap(tester, 'Report');
      await tester.ensureVisible(find.text('Child abuse'));
      await tap(tester, 'Child abuse');
      expect(find.textContaining('1098'), findsOneWidget);
      expect(fake.changes, isEmpty);
      await tap(tester, 'Send report');
      expect(fake.changes, ['report activity walk: child_abuse']);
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
    final fake = await open(tester, activity());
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
      activity(),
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
      activity(),
      prepare: (fake) => fake.detailsFailure = const AppException(
        AppFailure.networkUnavailable,
      ),
    );
    fake.detailsFailure = null;
    await tap(tester, 'Try again');
    expect(find.text('Market walk'), findsOneWidget);
  });

  testWidgets('the tapped card is shown while the page loads', (tester) async {
    final demo = DemoDiscoveryRepository(clock: () => now);
    final items = DemoItemRepository(demo);
    const item = ItemRef(ItemType.activity, 'spice');
    await show(
      tester,
      item: item,
      items: items,
      safety: items,
      preview: demo.find(item),
      wait: false,
    );
    expect(find.text('Spice market walk'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Join'), findsOneWidget);
  });

  group('An own draft', () {
    ActivityDetails draft() =>
        activity(role: PlanRole.host, status: PlanStatus.draft);

    PlanForm kept(String id) => PlanForm(
      type: PlanType.activity,
      clientId: 'client',
      startsAt: now,
      endsAt: now,
      capacity: 6,
    ).saved(id);

    testWidgets('is published from its page', (tester) async {
      store.kept = kept('walk');
      await open(tester, draft(), prepare: (fake) => fake.saved = true);
      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Only you see it until you publish it.'), findsOne);
      expect(find.bySemanticsLabel('Save'), findsNothing);
      await tap(tester, 'Edit');
      expect(edited, 1);
      await tap(tester, 'Publish');
      expect(maker.calls, ['publish walk']);
      expect(find.text('Your plan is on'), findsOneWidget);
      expect(store.kept, isNull);
    });

    testWidgets('stays when publishing is refused, and says why', (
      tester,
    ) async {
      store.kept = kept('another');
      maker.publishFailure = const AppException(
        AppFailure.validation,
        code: 'place_not_listed',
      );
      await open(tester, draft());
      await tap(tester, 'Publish');
      expect(find.textContaining('not listed any more'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);

      maker.publishFailure = const AppException(
        AppFailure.validation,
        code: 'profile_incomplete',
      );
      await tap(tester, 'Publish');
      expect(find.text('Finish your profile first'), findsOneWidget);
      expect(store.kept, isNotNull);
    });

    testWidgets('is deleted once the person is sure', (tester) async {
      await open(tester, draft());
      await tap(tester, 'Delete draft');
      await tap(tester, 'Keep it');
      expect(maker.calls, isEmpty);
      await tap(tester, 'Delete draft');
      await tap(tester, 'Delete draft');
      expect(maker.calls, ['cancel walk']);
      expect(find.text('Draft deleted'), findsOneWidget);
      expect(closed, 1);
    });

    testWidgets('stays when deleting fails', (tester) async {
      maker.cancelFailure = const AppException(AppFailure.networkUnavailable);
      await open(tester, draft());
      await tap(tester, 'Delete draft');
      await tap(tester, 'Delete draft');
      expect(closed, 0);
      expect(find.text('Draft'), findsOneWidget);
    });
  });

  testWidgets('a long text scrolls and the button stays', (tester) async {
    await open(tester, activity(description: 'Bring water. ' * 150));
    expect(find.text('Join').hitTestable(), findsOneWidget);
  });

  testWidgets('every page fits a small phone with large text', (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final item in const [
        ItemRef(ItemType.person, 'riya'),
        ItemRef(ItemType.activity, 'badminton'),
        ItemRef(ItemType.activity, 'card-games'),
        ItemRef(ItemType.event, 'mic'),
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
