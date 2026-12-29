import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_page.dart';

import 'fake_plan_host.dart';
import 'fake_plan_maker.dart';
import 'page_harness.dart';

void main() {
  late FakePlanMaker maker;
  late FakePlanFormStore store;
  late List<ItemRef> opened;
  late List<HomeDestination> destinations;
  late int closed;
  late int profiles;
  late int sessionsEnded;

  setUpAll(loadFonts);

  setUp(() {
    maker = FakePlanMaker();
    store = FakePlanFormStore();
    opened = [];
    destinations = [];
    closed = 0;
    profiles = 0;
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester, {
    ItemRef? draft,
    ({String name, bool isDark, double scale, Size size})? look,
  }) {
    final demo = DemoDiscoveryRepository(
      clock: () => harnessNow,
      delay: Duration.zero,
    );
    return showPage(
      tester,
      Scaffold(
        body: MakePlanPage(
          draft: draft,
          onOpen: destinations.add,
          onClose: () => closed++,
          onOpenPlan: opened.add,
          onFinishProfile: () => profiles++,
          onSessionEnded: () => sessionsEnded++,
        ),
      ),
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(demo),
        listRepositoryProvider.overrideWithValue(DemoListRepository(demo)),
        planMakerProvider.overrideWithValue(maker),
        planHostProvider.overrideWithValue(FakePlanHost()),
        planFormStoreProvider.overrideWithValue(store),
      ],
      isDark: look?.isDark ?? false,
      scale: look?.scale ?? 1,
      size: look?.size ?? const Size(390, 844),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final what = find.text(label).last;
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, int field, String words) async {
    await tester.enterText(find.byType(TextField).at(field), words);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
  }

  Future<void> describe(WidgetTester tester) async {
    await write(tester, 0, 'Board games night');
    await write(tester, 1, 'Bring a game you love.');
    await tap(tester, 'Board games');
    await tap(tester, 'Next');
  }

  /// Answers everything for an activity without a place.
  Future<void> toPreview(WidgetTester tester) async {
    await tap(tester, 'Small activity');
    await describe(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Decide the place later');
    await tap(tester, 'See how it looks');
    expect(find.text('What others see'), findsOneWidget);
  }

  testWidgets('makes and publishes an activity', (tester) async {
    await show(tester);
    await tap(tester, 'Small activity');
    expect(find.text('Activity, 1 of 4'), findsOneWidget);
    // Nothing goes on while something is missing.
    await tap(tester, 'Next');
    expect(find.text('Activity, 1 of 4'), findsOneWidget);
    await describe(tester);

    expect(find.text('5:00 PM'), findsOneWidget);
    expect(find.text('Tomorrow, 28 December'), findsOneWidget);
    expect(find.text('The same day, 2 hours'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Wednesday, 30 December'));
    await tester.pumpAndSettle();
    await tap(tester, 'Next');

    await write(tester, 0, 'river');
    await tap(tester, 'Riverside Café');
    await tap(tester, 'Everyone');
    await tap(tester, 'Next');

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    await tap(tester, 'I say yes first');
    await tap(tester, 'See how it looks');
    expect(find.text('6 of 7 left'), findsOneWidget);
    expect(find.text('Riverside Café'), findsOneWidget);
    expect(maker.calls, isEmpty);

    await tap(tester, 'Publish');
    expect(find.text('Your plan is on'), findsOneWidget);
    final sent = maker.sent!;
    expect(sent.capacity, 7);
    expect(sent.joining, JoiningRule.approval);
    expect(sent.place?.id, 'riverside');
    expect(sent.isPlacePublic, isTrue);
    expect(sent.area?.code, 'bharatpur');
    // 5 PM in Nepal.
    expect(sent.startsAt, DateTime.utc(2026, 12, 30, 11, 15));
    expect(maker.calls.last, 'publish plan');
    expect(store.kept, isNull);

    await tap(tester, 'See your plan');
    expect(opened, [const ItemRef(ItemType.activity, 'plan')]);
  });

  testWidgets('saves a draft without publishing it', (tester) async {
    await show(tester);
    await toPreview(tester);
    expect(
      find.text('Bharatpur. The place is not decided yet.'),
      findsOneWidget,
    );
    await tap(tester, 'Save as draft');
    expect(maker.calls, hasLength(1));
    expect(closed, 1);
    expect(store.kept, isNull);
  });

  testWidgets('publishing again never makes a second draft', (tester) async {
    await show(tester);
    await toPreview(tester);
    maker.publishFailure = const AppException(AppFailure.networkUnavailable);
    await tap(tester, 'Publish');
    expect(find.byType(SnackBar), findsOneWidget);
    expect(store.kept?.savedId, 'plan');
    maker.publishFailure = null;
    await tap(tester, 'Publish');
    expect(maker.calls.skip(1), ['publish plan', 'publish plan']);
    expect(find.text('Your plan is on'), findsOneWidget);
  });

  testWidgets('an event needs a place or a link', (tester) async {
    maker.published = PlanStatus.waitingForCheck;
    await show(tester);
    await tap(tester, 'Event');
    await describe(tester);
    await tap(tester, 'Next');
    // Still here.
    await tap(tester, 'Next');
    expect(find.text('Event, 3 of 4'), findsOneWidget);
    await write(tester, 1, 'meet.example');
    expect(
      find.text('Use a full address that starts with https://'),
      findsOneWidget,
    );
    await write(tester, 1, 'https://meet.example/a');
    await tap(tester, 'Next');
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text('50'), findsOneWidget);
    expect(find.text('Invited people'), findsNothing);
    await tap(tester, 'See how it looks');
    await tap(tester, 'Publish');
    expect(find.text('Our team is checking your event'), findsOneWidget);
    expect(maker.sent!.onlineLink, 'https://meet.example/a');
  });

  testWidgets('warns about an event that starts before the check', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, 'Event');
    await describe(tester);
    expect(find.textContaining('may not be on in time'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Today, 27 December'));
    await tester.pumpAndSettle();
    expect(find.textContaining('may not be on in time'), findsOneWidget);
    // It is a warning only.
    await tap(tester, 'Next');
    expect(find.text('Event, 3 of 4'), findsOneWidget);
  });

  testWidgets('changes a time with the wheels', (tester) async {
    await show(tester);
    await tap(tester, 'Small activity');
    await describe(tester);
    await tap(tester, '5:00 PM');
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 1, 1, 9, 30));
    await tap(tester, 'Done');
    expect(find.text('9:30 AM'), findsOneWidget);
    // The length stays.
    expect(find.text('11:30 AM'), findsOneWidget);
    await tap(tester, '11:30 AM');
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2026, 12, 28, 8));
    await tap(tester, 'Done');
    expect(find.text('It has to end after it starts.'), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.text('Activity, 2 of 4'), findsOneWidget);
  });

  testWidgets('leads to the answer that was refused', (tester) async {
    await show(tester);
    await toPreview(tester);
    maker.createFailure = const AppException(
      AppFailure.validation,
      statusCode: 400,
      code: 'contact_details_not_allowed',
      field: 'description',
    );
    await tap(tester, 'Publish');
    expect(find.text('Activity, 1 of 4'), findsOneWidget);
    expect(find.textContaining('phone numbers'), findsOneWidget);
    // It goes away once something is changed.
    await write(tester, 1, 'Bring a game.');
    expect(find.textContaining('phone numbers'), findsNothing);
  });

  testWidgets('asks for another place when one left the list', (tester) async {
    await show(tester);
    await toPreview(tester);
    maker.publishFailure = const AppException(
      AppFailure.unexpected,
      statusCode: 409,
      code: 'place_not_listed',
    );
    await tap(tester, 'Publish');
    expect(find.text('Activity, 3 of 4'), findsOneWidget);
    expect(find.textContaining('not listed any more'), findsOneWidget);
  });

  testWidgets('keeps the plan while the profile is unfinished', (tester) async {
    await show(tester);
    await toPreview(tester);
    maker.createFailure = const AppException(
      AppFailure.unexpected,
      statusCode: 409,
      code: 'profile_incomplete',
    );
    await tap(tester, 'Publish');
    await tap(tester, 'Finish profile');
    expect(profiles, 1);
    expect(store.kept?.title, 'Board games night');
  });

  testWidgets('says when there have been too many', (tester) async {
    await show(tester);
    await toPreview(tester);
    maker.createFailure = const AppException(
      AppFailure.rateLimited,
      statusCode: 429,
    );
    await tap(tester, 'Publish');
    expect(find.textContaining('as many plans as you can'), findsOneWidget);
  });

  testWidgets('carries on with what was left', (tester) async {
    await show(tester);
    await tap(tester, 'Small activity');
    await write(tester, 0, 'Tea walk');
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(closed, 1);
    expect(store.kept?.title, 'Tea walk');

    await tester.pumpWidget(const SizedBox());
    await show(tester);
    await tap(tester, 'Carry on with “Tea walk”');
    expect(find.text('Activity, 1 of 4'), findsOneWidget);
    expect(find.text('Tea walk'), findsOneWidget);
  });

  testWidgets('goes back one question at a time', (tester) async {
    await show(tester);
    await toPreview(tester);
    for (final step in ['4', '3', '2', '1']) {
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Activity, $step of 4'), findsOneWidget);
    }
  });

  testWidgets('says when the next one is possible', (tester) async {
    maker.left = (
      activities: PlanAllowance(
        left: 0,
        nextAt: harnessNow.add(const Duration(hours: 23)),
      ),
      events: const PlanAllowance(left: 2),
    );
    await show(tester);
    expect(find.text('Next one: Tomorrow at 9:00 AM'), findsOneWidget);
    expect(find.textContaining('2 left today'), findsOneWidget);
    await tap(tester, 'Small activity');
    expect(find.text('Activity, 1 of 4'), findsNothing);
  });

  testWidgets('leaves out a kind that is switched off', (tester) async {
    maker.left = (activities: const PlanAllowance(left: 5), events: null);
    await show(tester);
    expect(find.text('Event'), findsNothing);
  });

  testWidgets('offers another try, and ends the session', (tester) async {
    maker.allowanceFailure = const AppException(AppFailure.networkUnavailable);
    await show(tester);
    maker.allowanceFailure = null;
    await tap(tester, 'Try again');
    expect(find.text('Small activity'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    maker.allowanceFailure = const AppException(AppFailure.unauthorized);
    await show(tester);
    expect(sessionsEnded, 1);
  });

  testWidgets('a plan for a community names it', (tester) async {
    await show(tester);
    await tap(tester, 'Small activity');
    await describe(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Decide the place later');
    await tap(tester, 'Invited people');
    expect(find.text('Weekend Cyclists'), findsNothing);
    await tap(tester, 'My community');
    // They are in more than one, so they say which.
    await tap(tester, 'Weekend Cyclists');
    await tap(tester, 'See how it looks');
    await tap(tester, 'Publish');
    expect(maker.sent!.visibility, PlanVisibility.community);
    expect(maker.sent!.community?.id, 'cyclists');
  });

  group('changing a draft', () {
    const draft = ItemRef(ItemType.activity, 'plan');

    setUp(() {
      final startsAt = harnessNow.add(const Duration(days: 3));
      maker.existing = PlanForm(
        type: PlanType.activity,
        clientId: 'client',
        title: 'Card games',
        description: 'Bring a deck.',
        category: 'board-games',
        area: DemoDiscoveryRepository.homeArea,
        startsAt: startsAt,
        endsAt: startsAt.add(const Duration(hours: 2)),
        capacity: 6,
      );
    });

    testWidgets('saves it under its own id', (tester) async {
      // Another plan waits on the phone, and stays there.
      store.kept = maker.existing;
      await show(tester, draft: draft);
      expect(find.text('Activity, 1 of 4'), findsOneWidget);
      await write(tester, 0, 'Chess');
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      await tap(tester, 'Decide the place later');
      await tap(tester, 'See how it looks');
      await tap(tester, 'Save as draft');
      expect(maker.calls, ['update plan Chess']);
      expect(closed, 1);
      expect(store.kept?.title, 'Card games');
    });

    testWidgets('asks before changes are lost', (tester) async {
      await show(tester, draft: draft);
      await write(tester, 0, 'Chess');
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      await tap(tester, 'Keep editing');
      expect(closed, 0);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      await tap(tester, 'Leave');
      expect(closed, 1);
      expect(store.kept, isNull);
      expect(maker.calls, isEmpty);
    });

    testWidgets('leaves at once without changes', (tester) async {
      await show(tester, draft: draft);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(closed, 1);
    });

    testWidgets('offers another try, and ends the session', (tester) async {
      maker.answersFailure = const AppException(AppFailure.networkUnavailable);
      await show(tester, draft: draft);
      maker.answersFailure = null;
      await tap(tester, 'Try again');
      expect(find.text('Activity, 1 of 4'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      maker.answersFailure = const AppException(AppFailure.unauthorized);
      await show(tester, draft: draft);
      expect(sessionsEnded, 1);
    });
  });

  for (final look in looks) {
    for (final kind in ['Small activity', 'Event']) {
      testWidgets('$kind fits ${look.name}', (tester) async {
        maker.published = PlanStatus.waitingForCheck;
        await show(tester, look: look);
        await tap(tester, kind);
        await describe(tester);
        await tap(tester, 'Next');
        await write(tester, 0, 'Riverside Café');
        await tap(tester, 'Next');
        await tap(tester, 'See how it looks');
        // In very large text the buttons come after the words.
        await tester.scrollUntilVisible(find.text('Publish'), 200);
        await tap(tester, 'Publish');
        expect(
          find.text(
            kind == 'Event'
                ? 'Our team is checking your event'
                : 'Your plan is on',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
