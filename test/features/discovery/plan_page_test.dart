import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_page.dart';

import 'fake_item_repository.dart';
import 'fake_plan_host.dart';
import 'fake_plan_maker.dart';
import 'page_harness.dart';
import 'plan_samples.dart';

final class _Links implements ExternalLinkOpener {
  final checked = <Uri>[];

  @override
  Future<bool> open(Uri url) async => false;

  @override
  Future<bool> openChecked(Uri url) async {
    checked.add(url);
    return true;
  }
}

void main() {
  late FakePlanMaker maker;
  late FakePlanFormStore store;
  late FakePlanHost host;
  late FakeItemRepository items;
  late _Links links;
  late List<HomeDestination> opened;
  late int closed;
  late int sessionsEnded;

  setUpAll(loadFonts);

  setUp(() {
    maker = FakePlanMaker();
    store = FakePlanFormStore();
    host = FakePlanHost();
    links = _Links();
    opened = [];
    closed = 0;
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester,
    ItemDetails details, {
    ItemDetails? next,
    AppException? changeFailure,
    AppException? detailsFailure,
    ({String name, bool isDark, double scale, Size size})? look,
  }) {
    items = FakeItemRepository(details)
      ..next = next
      ..changeFailure = changeFailure
      ..detailsFailure = detailsFailure;
    return showPage(
      tester,
      PlanPage(
        plan: ItemRef.of(details.item),
        onOpen: opened.add,
        onClose: () => closed++,
        onSessionEnded: () => sessionsEnded++,
      ),
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(
            clock: () => harnessNow,
            delay: Duration.zero,
          ),
        ),
        itemRepositoryProvider.overrideWithValue(items),
        safetyRepositoryProvider.overrideWithValue(items),
        planMakerProvider.overrideWithValue(maker),
        planHostProvider.overrideWithValue(host),
        planFormStoreProvider.overrideWithValue(store),
        externalLinkOpenerProvider.overrideWithValue(links),
      ],
      isDark: look?.isDark ?? false,
      scale: look?.scale ?? 1,
      size: look?.size ?? const Size(390, 844),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  /// The page behind the plan that was opened last.
  PlanPart? part() => switch (opened.lastOrNull) {
    PlanPartDestination(:final part) => part,
    _ => null,
  };

  group('Taking part in an activity', () {
    testWidgets('joining shows the place to meet', (tester) async {
      await show(
        tester,
        activityWith(),
        next: activityWith(
          role: PlanRole.accepted,
          meetingPlace: 'North Gate',
          conversationId: 'chat',
        ),
      );
      expect(find.text('2 of 6 left'), findsOneWidget);
      expect(find.textContaining('Members see'), findsOneWidget);

      await tap(tester, 'Join');
      expect(items.changes, ['join walk']);
      expect(find.text('Going'), findsOneWidget);
      expect(find.text('North Gate'), findsOneWidget);

      await tap(tester, 'Open group chat');
      expect((opened.single as ChatDestination).conversationId, 'chat');
    });

    testWidgets('leaving asks first', (tester) async {
      await show(
        tester,
        activityWith(role: PlanRole.accepted, conversationId: 'chat'),
        next: activityWith(),
      );
      await tap(tester, 'Leave');
      await tap(tester, 'Not now');
      expect(items.changes, isEmpty);
      await tap(tester, 'Leave');
      await tap(tester, 'Leave');
      expect(items.changes, ['leave walk']);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('asking to join can be taken back', (tester) async {
      await show(
        tester,
        activityWith(joining: JoiningRule.approval),
        next: activityWith(role: PlanRole.pending),
      );
      expect(find.text('Asha says yes first.'), findsOneWidget);
      await tap(tester, 'Ask to join');
      expect(find.text('Requested'), findsOneWidget);
      await tap(tester, 'Take back request');
      await tap(tester, 'Take it back');
      expect(items.changes, ['join walk', 'leave walk']);
    });

    testWidgets('an invitation is accepted or refused', (tester) async {
      await show(tester, activityWith(role: PlanRole.invited));
      expect(find.text('Asha invites you'), findsOneWidget);
      await tap(tester, 'Accept');
      await tap(tester, 'No thanks');
      expect(items.changes, ['join walk', 'leave walk']);
    });

    testWidgets('an unfinished profile leads to finishing it', (tester) async {
      await show(
        tester,
        activityWith(),
        changeFailure: const AppException(
          AppFailure.validation,
          code: 'profile_incomplete',
        ),
      );
      await tap(tester, 'Join');
      await tap(tester, 'Finish profile');
      expect(opened.single, isA<FinishProfileDestination>());
    });

    testWidgets('a seat that just went loads the page again', (tester) async {
      await show(
        tester,
        activityWith(),
        changeFailure: const AppException(
          AppFailure.validation,
          code: 'activity_full',
        ),
      );
      await tap(tester, 'Join');
      expect(items.loads, 2);
      expect(find.textContaining('Something changed here'), findsOneWidget);
    });

    testWidgets('being offline keeps the page and its button', (tester) async {
      await show(
        tester,
        activityWith(),
        changeFailure: const AppException(AppFailure.networkUnavailable),
      );
      await tap(tester, 'Join');
      expect(find.textContaining('You\'re offline'), findsOneWidget);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('an ended session leaves the page', (tester) async {
      await show(
        tester,
        activityWith(),
        changeFailure: const AppException(AppFailure.unauthorized),
      );
      await tap(tester, 'Join');
      expect(sessionsEnded, 1);
    });

    testWidgets('a full one cannot be joined', (tester) async {
      await show(tester, activityWith(going: 6));
      await tap(tester, 'Full');
      expect(items.changes, isEmpty);
    });

    for (final (what, details, words) in [
      ('is closed', activityWith(canJoin: false), "You can't join this plan"),
      (
        'started',
        activityWith(startsIn: const Duration(hours: -1)),
        'has started',
      ),
      (
        'was cancelled',
        activityWith(status: PlanStatus.cancelled),
        'Asha cancelled this plan',
      ),
    ]) {
      testWidgets('one that $what leads to others', (tester) async {
        await show(tester, details);
        expect(find.textContaining(words), findsOneWidget);
        expect(find.text('Join'), findsNothing);
        await tap(tester, 'See other plans');
        expect(
          (opened.single as SectionDestination).section,
          HomeSection.activities,
        );
      });
    }

    testWidgets('members see who else is going', (tester) async {
      host.people[MemberStatus.accepted] = [
        memberOf(personOf('Asha'), MemberStatus.accepted),
      ];
      await show(tester, activityWith(role: PlanRole.accepted));
      await tester.tap(find.bySemanticsLabel(RegExp('4 .*going')));
      expect(part(), PlanPart.going);
    });

    testWidgets('it can be reported', (tester) async {
      await show(tester, activityWith());
      await menu(tester, 'Report');
      expect(find.text('Block'), findsNothing);
      await tap(tester, 'Report');
      await tap(tester, 'Scam');
      expect(items.changes.single, startsWith('report activity walk'));
    });
  });

  group('Hosting an activity', () {
    testWidgets('requests come first', (tester) async {
      await show(
        tester,
        activityWith(role: PlanRole.host, waiting: 3, conversationId: 'chat'),
      );
      expect(find.bySemanticsLabel('Save'), findsNothing);
      await tap(tester, 'See 3 requests');
      expect(part(), PlanPart.requests);
      await tap(tester, 'Invite');
      expect(part(), PlanPart.invite);
    });

    testWidgets('the menu leads to people and editing', (tester) async {
      await show(
        tester,
        activityWith(role: PlanRole.host, conversationId: 'chat'),
      );
      await menu(tester, 'More about this plan');
      await tap(tester, 'People going and invited');
      expect(part(), PlanPart.going);
      await menu(tester, 'More about this plan');
      await tap(tester, 'Edit');
      expect(part(), PlanPart.edit);
    });

    testWidgets('cancelling asks first', (tester) async {
      await show(
        tester,
        activityWith(role: PlanRole.host, conversationId: 'chat'),
      );
      await menu(tester, 'More about this plan');
      await tap(tester, 'Cancel this plan');
      expect(find.textContaining('cannot be undone'), findsOneWidget);
      await tap(tester, 'Keep it');
      expect(maker.calls, isEmpty);
      await menu(tester, 'More about this plan');
      await tap(tester, 'Cancel this plan');
      await tap(tester, 'Cancel this plan');
      expect(maker.calls, ['cancel walk']);
    });

    testWidgets('nothing can be changed once it started', (tester) async {
      await show(
        tester,
        activityWith(
          role: PlanRole.host,
          conversationId: 'chat',
          startsIn: const Duration(minutes: -5),
        ),
      );
      expect(find.bySemanticsLabel('More about this plan'), findsNothing);
      expect(find.text('Invite'), findsNothing);
      await tap(tester, 'People');
      expect(part(), PlanPart.going);
    });
  });

  group('An own draft', () {
    ActivityDetails draft() =>
        activityWith(role: PlanRole.host, status: PlanStatus.draft);

    PlanForm kept(String id) => PlanForm(
      type: PlanType.activity,
      clientId: 'client',
      startsAt: harnessNow,
      endsAt: harnessNow,
      capacity: 6,
    ).saved(id);

    testWidgets('is published from its page', (tester) async {
      store.kept = kept('walk');
      await show(tester, draft());
      expect(find.text('Draft'), findsOneWidget);
      await tap(tester, 'Edit');
      expect(part(), PlanPart.edit);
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
      await show(tester, draft());
      await tap(tester, 'Publish');
      expect(find.textContaining('not listed any more'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      expect(store.kept, isNotNull);
    });

    testWidgets('is deleted once the person is sure', (tester) async {
      await show(tester, draft());
      await tap(tester, 'Delete draft');
      await tap(tester, 'Keep it');
      expect(maker.calls, isEmpty);
      await tap(tester, 'Delete draft');
      await tap(tester, 'Delete draft');
      expect(maker.calls, ['cancel walk']);
      expect(closed, 1);
    });

    testWidgets('stays when deleting fails', (tester) async {
      maker.cancelFailure = const AppException(AppFailure.networkUnavailable);
      await show(tester, draft());
      await tap(tester, 'Delete draft');
      await tap(tester, 'Delete draft');
      expect(closed, 0);
      expect(find.text('Draft'), findsOneWidget);
    });
  });

  group('Going to an event', () {
    testWidgets('registering, and giving the seat back', (tester) async {
      await show(
        tester,
        eventWith(closesBefore: const Duration(hours: 2)),
        next: eventWith(role: PlanRole.registered),
      );
      expect(find.textContaining('Registration closes'), findsOneWidget);
      await tap(tester, 'Register');
      expect(find.text('Going'), findsOneWidget);
      await tap(tester, 'Give back my seat');
      await tap(tester, 'Give it back');
      expect(items.changes, ['join mic', 'leave mic']);
    });

    testWidgets('the newest update and the link are there', (tester) async {
      host.sent = [
        EventUpdate(
          id: 'one',
          text: 'Doors open at 6:30.',
          sentAt: harnessNow.subtract(const Duration(hours: 2)),
        ),
      ];
      final link = Uri.https('meet.test', '/mic');
      await show(
        tester,
        eventWith(role: PlanRole.registered, onlineLink: link),
      );
      await tap(tester, 'Doors open at 6:30.');
      expect(part(), PlanPart.updates);
      await tap(tester, 'Join online');
      expect(links.checked, [link]);
    });

    testWidgets('a cancelled one says who cancelled it', (tester) async {
      await show(tester, eventWith(status: PlanStatus.cancelled));
      expect(find.text('Priya cancelled this event'), findsOneWidget);
      expect(find.text('Register'), findsNothing);
    });
  });

  group('Organizing an event', () {
    testWidgets('leads to updates, people and the cover', (tester) async {
      await show(tester, eventWith(role: PlanRole.organizer));
      for (final (label, page) in [
        ('Send an update', PlanPart.newUpdate),
        ('People', PlanPart.guests),
        ('Cover', PlanPart.cover),
      ]) {
        await tap(tester, label);
        expect(part(), page);
      }
      await menu(tester, 'More about this plan');
      await tap(tester, 'All updates');
      expect(part(), PlanPart.updates);
    });

    testWidgets('has nobody to write to at first', (tester) async {
      await show(tester, eventWith(role: PlanRole.organizer, registered: 0));
      expect(find.text('Send an update'), findsNothing);
      expect(find.text('People'), findsOneWidget);
    });

    testWidgets('cancelling asks for the reason afterwards', (tester) async {
      await show(tester, eventWith(role: PlanRole.organizer));
      await menu(tester, 'More about this plan');
      await tap(tester, 'Cancel this event');
      await tap(tester, 'Cancel this event');
      expect(maker.calls, ['cancel mic']);
      expect(part(), PlanPart.sayWhy);
    });

    testWidgets('while the team checks, it can only be cancelled', (
      tester,
    ) async {
      await show(
        tester,
        eventWith(
          role: PlanRole.organizer,
          status: PlanStatus.waitingForCheck,
          registered: 0,
        ),
      );
      expect(find.text('Being checked'), findsOneWidget);
      await menu(tester, 'More about this plan');
      expect(find.text('Edit'), findsNothing);
      await tap(tester, 'Cancel this event');
      await tap(tester, 'Cancel this event');
      expect(maker.calls, ['cancel mic']);
      // Nobody was told, so there is nobody to explain it to.
      expect(opened, isEmpty);
    });

    testWidgets('a refusal is said with its reason', (tester) async {
      await show(
        tester,
        eventWith(
          role: PlanRole.organizer,
          status: PlanStatus.draft,
          refusal: 'Please say more.',
        ),
      );
      expect(find.text('Please say more.'), findsOneWidget);
      await tap(tester, 'Change and send again');
      expect(part(), PlanPart.edit);
    });

    testWidgets('a change that waits is said', (tester) async {
      await show(
        tester,
        eventWith(role: PlanRole.organizer, hasWaitingChange: true),
      );
      expect(find.text('Your change is being checked'), findsOneWidget);
    });
  });

  testWidgets('something that is gone says so without a reason', (
    tester,
  ) async {
    await show(
      tester,
      eventWith(),
      detailsFailure: const AppException(AppFailure.notFound),
    );
    expect(find.text('Not available'), findsOneWidget);
    await menu(tester, 'Close');
    expect(closed, 1);
  });

  testWidgets('a long text scrolls and the button stays', (tester) async {
    await show(tester, activityWith(description: 'Bring water. ' * 150));
    expect(find.text('Join').hitTestable(), findsOneWidget);
  });

  testWidgets('the tapped card is shown while the page loads', (tester) async {
    final demo = DemoDiscoveryRepository(clock: () => harnessNow);
    const plan = ItemRef(ItemType.activity, 'spice');
    final demoItems = DemoItemRepository(demo);
    await tester.pumpWidget(const SizedBox());
    await showPage(
      tester,
      PlanPage(
        plan: plan,
        preview: demo.find(plan),
        onOpen: opened.add,
        onClose: () => closed++,
        onSessionEnded: () => sessionsEnded++,
      ),
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(demo),
        itemRepositoryProvider.overrideWithValue(demoItems),
        planHostProvider.overrideWithValue(host),
      ],
      settle: false,
    );
    expect(find.text('Spice market walk'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Join'), findsOneWidget);
  });

  group('Every state fits', () {
    final states = [
      activityWith(joining: JoiningRule.approval),
      activityWith(role: PlanRole.host, waiting: 12, conversationId: 'chat'),
      activityWith(role: PlanRole.host, status: PlanStatus.draft),
      activityWith(status: PlanStatus.cancelled, conversationId: 'chat'),
      eventWith(cover: samplePhoto, role: PlanRole.registered),
      eventWith(role: PlanRole.organizer, hasWaitingChange: true),
      eventWith(
        role: PlanRole.organizer,
        status: PlanStatus.draft,
        refusal: 'Please say more.',
      ),
    ];
    for (final look in looks) {
      testWidgets(look.name, (tester) async {
        for (final details in states) {
          await tester.pumpWidget(const SizedBox());
          await show(tester, details, look: look);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
