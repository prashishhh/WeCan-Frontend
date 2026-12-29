import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_chat_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan_repository.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_controller.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_page.dart';

import 'fake_item_repository.dart';
import 'fake_plan_repository.dart';
import 'page_harness.dart';

void main() {
  late DemoDiscoveryRepository demo;
  late FakePlanRepository plans;
  late FakeItemRepository items;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  OwnPlan plan(
    String id, {
    PlanType type = PlanType.activity,
    PlanRole role = PlanRole.accepted,
    PlanStatus status = PlanStatus.published,
    int days = 1,
    int waiting = 0,
    String? hostName = 'Asha',
    int? going,
    int? capacity,
    String? conversationId,
  }) => OwnPlan(
    id: id,
    type: type,
    title: 'Plan $id',
    startsAt: harnessNow.add(Duration(days: days)),
    endsAt: harnessNow.add(Duration(days: days, hours: 2)),
    status: status,
    role: role,
    waiting: waiting,
    hostName: hostName,
    going: going,
    capacity: capacity,
    conversationId: conversationId,
  );

  setUpAll(loadFonts);

  setUp(() async {
    demo = DemoDiscoveryRepository(
      clock: () => harnessNow,
      delay: Duration.zero,
    );
    plans = FakePlanRepository();
    items = FakeItemRepository(
      (await DemoItemRepository(demo)
              .page(const ItemRef(ItemType.activity, 'water')))
          .details,
    );
    opened = [];
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester, {
    PlanRepository? from,
    ItemRepository? changing,
    ({String name, bool isDark, double scale, Size size})? look,
  }) => showPage(
    tester,
    Scaffold(
      body: PlansPage(
        onOpen: opened.add,
        onSessionEnded: () => sessionsEnded++,
      ),
    ),
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(demo),
      planRepositoryProvider.overrideWithValue(from ?? plans),
      itemRepositoryProvider.overrideWithValue(changing ?? items),
    ],
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('puts answers first, then the next plan, then the rest', (
    tester,
  ) async {
    final invitation = plan('invited', role: PlanRole.invited, days: 3);
    plans
      ..answers = [
        [invitation],
      ]
      ..current[PlanType.activity] = [
        plan('draft', role: PlanRole.host, status: PlanStatus.draft),
        plan('next', going: 5, capacity: 6),
        invitation,
        plan('asked', role: PlanRole.pending, days: 4),
      ];
    await show(
      tester,
      look: (
        name: 'tall',
        isDark: false,
        scale: 1,
        size: const Size(390, 1600),
      ),
    );
    // Nothing shows twice.
    expect(find.textContaining('Plan invited'), findsOneWidget);
    expect(find.text('Asha invites you'), findsOneWidget);
    expect(find.text('Going, with Asha. 5 of 6 going'), findsOneWidget);
    expect(find.text('Requested'), findsOneWidget);
    final order = [
      top(tester, 'Asha invites you'),
      top(tester, 'Plan next'),
      top(tester, 'Plan asked'),
      top(tester, 'Not published yet'),
      top(tester, 'Plan draft'),
    ];
    expect(order, [...order]..sort());
    expect(find.text('Only you see it'), findsOneWidget);
  });

  testWidgets('accepts an invitation', (tester) async {
    final invitation = plan('invited', role: PlanRole.invited);
    plans
      ..answers = [
        [invitation],
      ]
      ..current[PlanType.activity] = [invitation];
    await show(tester);
    plans.answers = [[]];
    await tap(tester, find.text('Accept'));
    expect(items.changes, ['join invited']);
    expect(find.text('Accept'), findsNothing);
  });

  testWidgets('refuses an invitation', (tester) async {
    plans.answers = [
      [plan('invited', role: PlanRole.invited)],
    ];
    await show(tester);
    await tap(tester, find.text('No thanks'));
    expect(items.changes, ['leave invited']);
  });

  testWidgets('says why an answer did not work', (tester) async {
    plans.answers = [
      [plan('invited', role: PlanRole.invited)],
    ];
    items.changeFailure = const AppException(
      AppFailure.validation,
      statusCode: 409,
      code: 'activity_full',
    );
    await show(tester);
    await tap(tester, find.text('Accept'));
    expect(items.changes, ['join invited']);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('leads to the people who want to join', (tester) async {
    plans.answers = [
      [plan('mine', role: PlanRole.host, waiting: 3)],
    ];
    await show(tester);
    expect(find.text('3 people want to join'), findsOneWidget);
    await tap(tester, find.text('See requests'));
    expect((opened.single as PlanPartDestination).plan.id, 'mine');
  });

  testWidgets('loads more answers when asked', (tester) async {
    plans.answers = [
      [plan('one', role: PlanRole.host, waiting: 1)],
      [plan('two', role: PlanRole.host, waiting: 2)],
    ];
    await show(tester);
    expect(find.text('1 person wants to join'), findsOneWidget);
    await tap(tester, find.text('Show more'));
    expect(find.text('2 people want to join'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('shows invitations in the list when answers fail', (
    tester,
  ) async {
    plans
      ..answersFailure = const AppException(AppFailure.server)
      ..current[PlanType.activity] = [plan('invited', role: PlanRole.invited)];
    await show(tester);
    expect(find.text('Invited'), findsOneWidget);
    expect(find.text('Plan invited'), findsOneWidget);
  });

  testWidgets('opens the chat of a plan, and the plan itself', (tester) async {
    plans.current[PlanType.activity] = [
      plan('next', conversationId: 'c1'),
      plan('later', days: 2, conversationId: 'c2'),
    ];
    await show(tester);
    await tap(tester, find.text('Open chat'));
    expect((opened.last as ChatDestination).conversationId, 'c1');
    await tap(tester, find.bySemanticsLabel('Open the chat of Plan later'));
    expect((opened.last as ChatDestination).conversationId, 'c2');
    await tap(tester, find.text('Plan later'));
    expect((opened.last as PlanDestination).plan.id, 'later');
  });

  testWidgets('shows past plans, and how each one went', (tester) async {
    plans
      ..current[PlanType.activity] = [plan('next')]
      ..past[PlanType.activity] = [
        plan('joined', status: PlanStatus.completed, days: -2),
        plan(
          'hosted',
          status: PlanStatus.completed,
          role: PlanRole.host,
          days: -3,
        ),
        plan('gone', status: PlanStatus.cancelled, days: -4),
      ];
    await show(tester);
    await tap(tester, find.text('Past'));
    expect(find.text('You joined'), findsOneWidget);
    expect(find.text('You hosted'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Plan next'), findsNothing);
  });

  testWidgets('says that there are no past plans', (tester) async {
    await show(tester);
    await tap(tester, find.text('Past'));
    expect(find.text('Plans that are over will show here.'), findsOneWidget);
  });

  testWidgets('shows events with their numbers and their check', (
    tester,
  ) async {
    plans.current[PlanType.event] = [
      plan('next', type: PlanType.event, role: PlanRole.registered),
      plan(
        'later',
        type: PlanType.event,
        role: PlanRole.registered,
        days: 2,
        going: 12,
        capacity: 40,
      ),
      plan(
        'mine',
        type: PlanType.event,
        role: PlanRole.organizer,
        status: PlanStatus.waitingForCheck,
        days: 3,
      ),
    ];
    await show(tester);
    await tap(tester, find.text('Events'));
    expect(find.text('With Asha · 12 of 40 registered'), findsOneWidget);
    await tester.ensureVisible(find.text('Being checked'));
    expect(find.text('Our team looks at it first'), findsOneWidget);
  });

  testWidgets('helps somebody without plans', (tester) async {
    await show(tester);
    expect(find.text('Nothing planned yet'), findsOneWidget);
    await tap(tester, find.text('Make a plan'));
    expect(opened.last, isA<MakePlanDestination>());
    await tap(tester, find.text('Look around'));
    expect((opened.last as SectionDestination).section, HomeSection.activities);
  });

  testWidgets('leaves out a kind that is switched off', (tester) async {
    plans
      ..failures[PlanType.event] = const AppException(
        AppFailure.notFound,
        statusCode: 404,
      )
      ..current[PlanType.activity] = [plan('next')];
    await show(tester);
    expect(find.text('Activities'), findsOneWidget);
    expect(find.text('Events'), findsNothing);
    expect(find.text('Plan next'), findsOneWidget);
  });

  testWidgets('switches at once, and the chosen name is the larger one', (
    tester,
  ) async {
    plans
      ..current[PlanType.activity] = [plan('walk')]
      ..current[PlanType.event] = [plan('concert')];
    await show(tester);
    double height(String name) => tester.getRect(find.text(name)).height;
    expect(height('Activities'), greaterThan(height('Events') * 1.4));

    await tester.tap(find.text('Events'));
    // No spinner in between: the list was loaded already.
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Plan concert'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 60));
    final between = height('Events');
    await tester.pumpAndSettle();
    expect(height('Events'), greaterThan(between));
    expect(height('Events'), greaterThan(height('Activities') * 1.4));
  });

  testWidgets('tries again when the other list failed behind this one', (
    tester,
  ) async {
    plans
      ..failures[PlanType.event] = const AppException(
        AppFailure.networkUnavailable,
      )
      ..current[PlanType.event] = [plan('concert')];
    await show(tester);
    plans.failures.clear();
    await tap(tester, find.text('Events'));
    expect(find.text('Plan concert'), findsOneWidget);
  });

  testWidgets('ends the session when the backend asks for it', (tester) async {
    plans.failures[PlanType.activity] = const AppException(
      AppFailure.unauthorized,
      statusCode: 401,
    );
    await show(tester);
    expect(sessionsEnded, 1);
  });

  testWidgets('offers another try when nothing loads', (tester) async {
    plans.failures[PlanType.activity] = const AppException(
      AppFailure.networkUnavailable,
    );
    await show(tester);
    plans.failures.clear();
    plans.current[PlanType.activity] = [plan('next')];
    await tap(tester, find.text('Try again'));
    expect(find.text('Plan next'), findsOneWidget);
  });

  testWidgets('the sample invitation becomes a plan with a chat', (
    tester,
  ) async {
    await show(
      tester,
      from: DemoPlanRepository(demo),
      changing: DemoItemRepository(demo),
    );
    expect(find.text('Nima invites you'), findsOneWidget);
    await tap(tester, find.text('Accept'));
    expect(find.text('Nima invites you'), findsNothing);
    expect(find.textContaining('With Nima'), findsOneWidget);
  });

  test('the sample invitation has a group chat once accepted', () async {
    final chats = DemoChatRepository(demo);
    await expectLater(
      chats.conversation('group-water'),
      throwsA(isA<AppException>()),
    );
    await DemoItemRepository(demo)
        .join(const ItemRef(ItemType.activity, 'water'));
    final chat = await chats.conversation('group-water');
    expect(chat.isGroup, isTrue);
    expect(chat.groupTitle, 'Evening by the water');
    final messages = await chats.messages('group-water');
    expect(messages.messages.single.senderName, 'Nima');
  });

  testWidgets('brings a draft that was just saved into view', (tester) async {
    plans.current[PlanType.event] = [
      for (var day = 1; day <= 20; day++) plan('$day', type: PlanType.event),
      for (var day = 21; day <= 40; day++)
        plan(
          'draft $day',
          type: PlanType.event,
          role: PlanRole.organizer,
          status: PlanStatus.draft,
          days: day,
        ),
    ];
    await show(tester);
    ProviderScope.containerOf(tester.element(find.byType(PlansPage)))
        .read(planToShowProvider.notifier)
        .show(const ItemRef(ItemType.event, 'draft 24'));
    await tester.pumpAndSettle();
    expect(find.text('Plan draft 24').hitTestable(), findsOneWidget);
  });

  for (final look in looks) {
    for (final newcomer in [false, true]) {
      testWidgets('fits ${look.name}${newcomer ? ', without plans' : ''}', (
        tester,
      ) async {
        demo = DemoDiscoveryRepository(
          clock: () => harnessNow,
          delay: Duration.zero,
          isNewcomer: newcomer,
        );
        await show(tester, from: DemoPlanRepository(demo), look: look);
        final list = find.byType(Scrollable).first;
        await tester.fling(list, const Offset(0, -3000), 4000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
