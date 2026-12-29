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
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan_repository.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/shell/home_shell.dart';

import 'fake_discovery_repository.dart';
import 'fake_plan_repository.dart';
import 'fake_profile_repository.dart';
import 'now_samples.dart';

const _bharatpur = Area(
  code: 'bharatpur',
  name: 'Bharatpur',
  district: 'Chitwan',
);
const _pokhara = Area(code: 'pokhara', name: 'Pokhara', district: 'Kaski');

final class _LinkOpener implements ExternalLinkOpener {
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
  late DateTime clock;
  late List<HomeDestination> opened;
  late int sessionsEnded;
  late _LinkOpener links;
  late FakeProfileRepository profile;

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
    clock = now;
    opened = [];
    sessionsEnded = 0;
    links = _LinkOpener();
    profile = FakeProfileRepository();
  });

  Future<void> show(
    WidgetTester tester,
    DiscoveryRepository repository, {
    ThemeData? theme,
    double textScale = 1,
    // Tall enough to build the whole page unless a test asks otherwise.
    Size size = const Size(390, 3400),
    bool wait = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => clock),
          discoveryRepositoryProvider.overrideWithValue(repository),
          planRepositoryProvider.overrideWithValue(
            repository is DemoDiscoveryRepository
                ? DemoPlanRepository(repository)
                : FakePlanRepository(),
          ),
          externalLinkOpenerProvider.overrideWithValue(links),
          profileRepositoryProvider.overrideWithValue(profile),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: HomeShell(
            onOpen: opened.add,
            onSessionEnded: () => sessionsEnded++,
          ),
        ),
      ),
    );
    if (wait) await tester.pumpAndSettle();
  }

  const empty = DiscoveryHome(
    area: _bharatpur,
    people: [],
    activities: [],
    events: [],
    communities: [],
    places: [],
    opportunities: [],
  );

  group('sample data fits', () {
    for (final (name, theme, scale, size) in [
      ('light', AppTheme.light, 1.0, const Size(390, 844)),
      ('dark', AppTheme.dark, 1.0, const Size(390, 844)),
      ('small phone', AppTheme.light, 1.0, const Size(320, 568)),
      ('large text', AppTheme.light, 2.0, const Size(320, 640)),
      ('largest text', AppTheme.light, 3.1, const Size(390, 844)),
    ]) {
      testWidgets(name, (tester) async {
        await show(
          tester,
          DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
          theme: theme,
          textScale: scale,
          size: size,
        );
        // An overflow anywhere on the page fails the test.
        await tester.scrollUntilVisible(
          find.text('Music by the river'),
          300,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 80,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('buttons are large enough and have a label', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
    );
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.bySemanticsLabel('Notifications, 4 unread'), findsOneWidget);
    expect(find.bySemanticsLabel('See all, Events'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('shows the outline while loading', (tester) async {
    await show(tester, DemoDiscoveryRepository(clock: () => now), wait: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Skeleton), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 700));
    expect(find.byType(Skeleton), findsNothing);
    expect(find.text('Spice market walk'), findsOneWidget);
  });

  testWidgets('says when and where in Nepal', (tester) async {
    await show(
      tester,
      DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
    );
    expect(find.text('Today, 6:00 PM'), findsOneWidget);
    expect(find.text('Tomorrow at 5:30 AM'), findsOneWidget);
    expect(find.text('Friday at 4:00 PM'), findsOneWidget);
    expect(find.text('Closes 10 January'), findsOneWidget);
    expect(find.text('Café · River Road'), findsOneWidget);
  });

  testWidgets('a feature that is off leaves no trace', (tester) async {
    await show(
      tester,
      FakeDiscoveryRepository(
        const DiscoveryHome(area: _bharatpur, nowIsOn: false, places: []),
      ),
    );
    expect(find.text('We Can Now'), findsNothing);
    for (final name in ['People', 'Activities', 'Events', 'Communities']) {
      expect(find.text(name), findsNothing);
    }
    // The shortcut and the row; places is on but empty.
    expect(find.text('Places'), findsNWidgets(2));
    expect(find.text('No places here yet.'), findsOneWidget);
  });

  testWidgets('an empty page offers another area', (tester) async {
    await show(tester, FakeDiscoveryRepository(empty));
    expect(find.text('Nobody to show yet.'), findsOneWidget);
    expect(find.text('Look in another area'), findsNWidgets(6));
    expect(find.text('See all'), findsNothing);
    expect(find.text('Nothing planned yet'), findsOneWidget);
  });

  testWidgets('somebody new sees which steps are left', (tester) async {
    await show(
      tester,
      FakeDiscoveryRepository(
        const DiscoveryHome(
          area: null,
          missing: [ProfileStep.bio, ProfileStep.photo],
        ),
      ),
    );
    expect(find.text('All Nepal'), findsOneWidget);
    expect(find.textContaining('2 short steps left'), findsOneWidget);
    expect(find.text('Nothing planned yet'), findsNothing);
    await tester.tap(find.text('Finish your profile'));
    expect(opened.single, isA<FinishProfileDestination>());
  });

  testWidgets('a photo that is being checked is no step', (tester) async {
    profile.kept = [samplePhoto('p1', state: PhotoState.waiting)];
    final repository = FakeDiscoveryRepository(
      const DiscoveryHome(
        area: null,
        missing: [ProfileStep.bio, ProfileStep.photo],
      ),
    );
    await show(tester, repository);
    expect(find.textContaining('One short step left'), findsOneWidget);

    repository.answer = const DiscoveryHome(
      area: null,
      missing: [ProfileStep.photo],
    );
    await tester.pumpWidget(const SizedBox());
    await show(tester, repository);
    await tester.tap(find.text('We are checking your photo'));
    expect(opened.single, isA<ProfileDestination>());
  });

  testWidgets('counts unread notifications up to 99', (tester) async {
    await show(
      tester,
      FakeDiscoveryRepository(
        const DiscoveryHome(area: _bharatpur, unread: 100),
      ),
    );
    expect(find.text('99+'), findsOneWidget);
  });

  group('We Can Now', () {
    Future<void> showSession(WidgetTester tester, NowSession? session) => show(
      tester,
      FakeDiscoveryRepository(
        DiscoveryHome(area: _bharatpur, nowSession: session),
      ),
    );

    testWidgets('asks when there is no session', (tester) async {
      await showSession(tester, null);
      await tester.tap(find.text("I'm free"));
      expect(opened.single, isA<NowStartDestination>());
      // The ring shows who else is free.
      await tester.tap(find.bySemanticsLabel("See who's free now"));
      expect(opened.last, isA<NowDestination>());
    });

    testWidgets('counts down, then asks again', (tester) async {
      await showSession(
        tester,
        nowSession(
          endsAt: now.add(const Duration(minutes: 95)),
          category: const Choice(code: 'tea', name: 'Coffee and tea'),
          waiting: 2,
        ),
      );
      expect(find.text('Free until 11:35 AM'), findsOneWidget);
      expect(find.text('Coffee and tea, 1 hr 35 min left'), findsOneWidget);
      await tester.tap(find.text('2 requests'));
      expect(opened.single, isA<NowRequestsDestination>());

      clock = now.add(const Duration(minutes: 96));
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Free right now?'), findsOneWidget);
    });

    testWidgets('leads to the chat once matched', (tester) async {
      await showSession(
        tester,
        nowSession(endsAt: now.add(const Duration(hours: 1)), meeting: 'Riya'),
      );
      expect(find.text("You're meeting Riya"), findsOneWidget);
      await tester.tap(find.text('Open chat'));
      expect(
        opened.single,
        isA<ChatDestination>().having(
          (one) => one.conversationId,
          'conversationId',
          'c1',
        ),
      );
    });

    testWidgets('says when it is paused', (tester) async {
      await showSession(
        tester,
        nowSession(
          endsAt: now.add(const Duration(hours: 1)),
          status: NowStatus.paused,
        ),
      );
      expect(find.text('Paused'), findsOneWidget);
    });
  });

  group('failures', () {
    Future<FakeDiscoveryRepository> fail(
      WidgetTester tester,
      AppFailure failure,
    ) async {
      final repository = FakeDiscoveryRepository(empty)
        ..homeFailure = AppException(failure);
      await show(tester, repository);
      return repository;
    }

    testWidgets('offline, then works again', (tester) async {
      final repository = await fail(tester, AppFailure.networkUnavailable);
      expect(find.text("You're offline"), findsOneWidget);
      repository.homeFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Bharatpur'), findsOneWidget);
    });

    testWidgets('a server error', (tester) async {
      await fail(tester, AppFailure.server);
      expect(find.text("Something didn't load"), findsOneWidget);
    });

    testWidgets('an account that may not use it gets no retry', (tester) async {
      await fail(tester, AppFailure.forbidden);
      expect(find.text('Not available'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('an ended session leaves the page', (tester) async {
      await fail(tester, AppFailure.unauthorized);
      expect(sessionsEnded, 1);
    });

    testWidgets('plans that cannot be read are not called empty', (
      tester,
    ) async {
      final repository = FakeDiscoveryRepository(empty)
        ..plansFailure = const AppException(AppFailure.server);
      await show(tester, repository);
      expect(find.text('Bharatpur'), findsOneWidget);
      expect(find.text('Your plans'), findsNothing);
    });

    testWidgets('a failed refresh keeps the page', (tester) async {
      final repository = FakeDiscoveryRepository(empty);
      await show(tester, repository, size: const Size(390, 844));
      repository.homeFailure = const AppException(
        AppFailure.networkUnavailable,
      );
      await tester.fling(
        find.text('Free right now?'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(repository.asked, hasLength(2));
      expect(find.text('Bharatpur'), findsOneWidget);
      expect(find.textContaining("Couldn't refresh"), findsOneWidget);
    });
  });

  group('places', () {
    Place place({String? address, String? photo}) => Place(
      id: 'p',
      name: 'City Park',
      category: const Choice(code: 'park', name: 'Parks and gardens'),
      area: _bharatpur,
      address: address,
      cover: photo == null
          ? null
          : PhotoLinks(
              small: photo,
              large: 'assets/demo/missing-large.jpg',
              expiresAt: now.add(const Duration(hours: 1)),
            ),
    );
    DiscoveryHome home(Place place) =>
        DiscoveryHome(area: _bharatpur, places: [place]);

    testWidgets('use the area when there is no address', (tester) async {
      await show(tester, FakeDiscoveryRepository(home(place())));
      expect(find.text('Park · Bharatpur'), findsOneWidget);
      expect(find.byType(PlacePicture), findsOneWidget);
    });

    testWidgets('show the small photo', (tester) async {
      await show(
        tester,
        FakeDiscoveryRepository(
          home(place(photo: 'assets/demo/place_cafe.jpg')),
        ),
      );
      expect(find.text('Park · Bharatpur'), findsOneWidget);
      expect(find.byType(PlacePicture), findsNothing);
    });

    testWidgets('fall back to the drawing when the photo does not load', (
      tester,
    ) async {
      await show(
        tester,
        FakeDiscoveryRepository(home(place(photo: 'assets/demo/missing.jpg'))),
        wait: false,
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Park · Bharatpur'), findsOneWidget);
      expect(find.byType(PlacePicture), findsOneWidget);
    });

    testWidgets('load again when the links run out', (tester) async {
      final repository = FakeDiscoveryRepository(
        home(place(photo: 'assets/demo/place_cafe.jpg')),
      );
      await show(tester, repository);
      await tester.pump(const Duration(minutes: 59));
      expect(repository.asked, hasLength(1));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(repository.asked, hasLength(2));
      expect(find.byType(Skeleton), findsNothing);
    });
  });

  testWidgets('looks at another area and comes back', (tester) async {
    final repository = FakeDiscoveryRepository(empty)..areas = [_pokhara];
    await show(tester, repository, size: const Size(390, 844));

    await tester.tap(find.text('Bharatpur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'p');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(repository.searched, isEmpty);
    await tester.enterText(find.byType(TextField), 'po');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'pok');
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    // Only after a pause in typing.
    expect(repository.searched, ['pok']);
    expect(find.text('Kaski'), findsOneWidget);
    await tester.tap(find.text('Pokhara'));
    await tester.pumpAndSettle();
    expect(repository.asked, [null, _pokhara]);

    await tester.tap(find.text('Bharatpur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to your area'));
    await tester.pumpAndSettle();
    expect(repository.asked, [null, _pokhara, null]);
  });

  testWidgets('taps say where to go, and tabs open in place', (tester) async {
    await show(
      tester,
      DemoDiscoveryRepository(clock: () => now, delay: Duration.zero),
    );
    await tester.tap(find.text('Spice market walk'));
    expect(
      opened.single,
      isA<ItemDestination>().having((d) => d.item.id, 'item', 'spice'),
    );
    await tester.tap(find.bySemanticsLabel('See all, Your plans'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(find.text('Nima invites you'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Spice market walk'), findsOneWidget);
  });

  test('sample plans count as plans', () async {
    final repository = DemoDiscoveryRepository(
      clock: () => now,
      delay: Duration.zero,
    );
    expect(
      OwnPlan.upcoming(await repository.ownPlans(), now: now, limit: 9),
      hasLength(4),
    );
  });

  testWidgets('the page scrolls behind the clock without a bar', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    await show(
      tester,
      DemoDiscoveryRepository(clock: () => now),
      size: const Size(390, 844),
    );
    // The header starts below the clock.
    expect(tester.getTopLeft(find.text('Bharatpur')).dy, greaterThan(59));
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bharatpur').hitTestable(), findsNothing);
    expect(tester.getTopLeft(find.byType(CustomScrollView).first).dy, 0);
  });
}
