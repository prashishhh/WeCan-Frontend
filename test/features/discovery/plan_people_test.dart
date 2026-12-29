import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plan_people/invite_page.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_page.dart';

import 'fake_item_repository.dart';
import 'fake_plan_host.dart';
import 'page_harness.dart';
import 'plan_samples.dart';

void main() {
  late FakePlanHost host;
  late FakeItemRepository items;
  late List<HomeDestination> opened;
  late int sessionsEnded;

  final sita = personOf('Sita');
  final bikash = personOf('Bikash', isListed: false);

  setUpAll(loadFonts);

  setUp(() {
    host = FakePlanHost()
      ..people[MemberStatus.pending] = [
        memberOf(sita, MemberStatus.pending),
        memberOf(bikash, MemberStatus.pending),
      ]
      ..people[MemberStatus.accepted] = [
        memberOf(personOf('Asha', isYou: true), MemberStatus.accepted),
        memberOf(personOf('Riya'), MemberStatus.accepted),
      ]
      ..people[MemberStatus.invited] = [
        memberOf(personOf('Kiran'), MemberStatus.invited),
      ]
      ..connected = [personOf('Kiran'), personOf('Maya'), sita];
    opened = [];
    sessionsEnded = 0;
  });

  Future<void> show(
    WidgetTester tester,
    ActivityDetails details, {
    MemberStatus first = MemberStatus.pending,
    bool invites = false,
    ({String name, bool isDark, double scale, Size size})? look,
  }) {
    items = FakeItemRepository(details);
    return showPage(
      tester,
      invites
          ? InvitePage(
              plan: walk,
              onOpen: opened.add,
              onBack: () {},
              onSessionEnded: () => sessionsEnded++,
            )
          : PlanPeoplePage(
              plan: walk,
              first: first,
              onOpen: opened.add,
              onBack: () {},
              onSessionEnded: () => sessionsEnded++,
            ),
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(clock: () => harnessNow),
        ),
        itemRepositoryProvider.overrideWithValue(items),
        safetyRepositoryProvider.overrideWithValue(items),
        planHostProvider.overrideWithValue(host),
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

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  ActivityDetails hosted({int going = 4, int waiting = 2}) =>
      activityWith(role: PlanRole.host, going: going, waiting: waiting);

  group('Requests', () {
    testWidgets('are accepted one by one', (tester) async {
      await show(tester, hosted());
      expect(find.text('2 seats left'), findsOneWidget);
      expect(find.text('Sita'), findsOneWidget);
      await press(tester, 'Accept, Sita');
      expect(host.changes, ['accept sita']);
      expect(find.text('Sita'), findsNothing);
      expect(find.text('Bikash'), findsOneWidget);
    });

    testWidgets('are declined after a question', (tester) async {
      await show(tester, hosted());
      await press(tester, 'Decline, Sita');
      expect(find.textContaining('cannot ask again'), findsOneWidget);
      await tap(tester, 'Go back');
      expect(host.changes, isEmpty);
      await press(tester, 'Decline, Sita');
      await tap(tester, 'Decline');
      expect(host.changes, ['decline sita']);
    });

    testWidgets('cannot be accepted without a seat', (tester) async {
      await show(tester, hosted(going: 6));
      expect(find.textContaining('No seats left'), findsOneWidget);
      await press(tester, 'Accept, Sita');
      expect(host.changes, isEmpty);
    });

    testWidgets('stay when the answer did not arrive', (tester) async {
      host.changeFailure = const AppException(AppFailure.networkUnavailable);
      await show(tester, hosted());
      await press(tester, 'Accept, Sita');
      expect(find.textContaining('You\'re offline'), findsOneWidget);
      expect(find.text('Sita'), findsOneWidget);
    });

    testWidgets('lead to a profile only when there is one', (tester) async {
      await show(tester, hosted());
      await tap(tester, 'Bikash');
      expect(opened, isEmpty);
      await tap(tester, 'Sita');
      expect(opened.single, isA<RefDestination>());
    });

    testWidgets('can be reported, and the person blocked', (tester) async {
      await show(tester, hosted());
      await press(tester, 'Report or block Sita');
      await tap(tester, 'Report');
      await tap(tester, 'Harassment');
      await press(tester, 'Report or block Sita');
      await tap(tester, 'Block');
      await tap(tester, 'Block');
      expect(items.changes, ['report person sita: harassment', 'block sita']);
    });
  });

  group('Going and invited', () {
    testWidgets('the host removes somebody', (tester) async {
      await show(tester, hosted(), first: MemberStatus.accepted);
      expect(find.text('You'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove, Asha'), findsNothing);
      await press(tester, 'Remove, Riya');
      await tap(tester, 'Remove');
      expect(host.changes, ['remove riya']);
    });

    testWidgets('an invitation is taken back', (tester) async {
      await show(tester, hosted());
      await tap(tester, 'Invited');
      await press(tester, 'Take back, Kiran');
      await tap(tester, 'Take back');
      expect(host.changes, ['remove kiran']);
      expect(find.text('Nobody invited yet'), findsOneWidget);
      await tap(tester, 'Invite');
      expect((opened.single as PlanPartDestination).part, PlanPart.invite);
    });

    testWidgets('members see who is going and change nothing', (tester) async {
      await show(tester, activityWith(role: PlanRole.accepted));
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Sita'), findsNothing);
      expect(find.text('Requests'), findsNothing);
      expect(find.bySemanticsLabel('Remove, Riya'), findsNothing);
    });

    testWidgets('nobody is removed once it started', (tester) async {
      await show(
        tester,
        activityWith(
          role: PlanRole.host,
          startsIn: const Duration(minutes: -5),
        ),
      );
      expect(find.text('Riya'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove, Riya'), findsNothing);
      expect(find.text('Invite'), findsNothing);
    });
  });

  group('Inviting', () {
    testWidgets('shows how everybody stands', (tester) async {
      await show(tester, hosted(), invites: true);
      expect(find.bySemanticsLabel('Invite, Kiran'), findsNothing);
      expect(find.text('Asked to join'), findsOneWidget);
      await press(tester, 'Invite, Maya');
      await press(tester, 'Accept, Sita');
      expect(host.changes, ['invite maya', 'accept sita']);
      expect(find.text('Invited'), findsNWidgets(2));
      expect(find.text('Going'), findsOneWidget);
    });

    testWidgets('says it when somebody is in already', (tester) async {
      host.changeFailure = const AppException(
        AppFailure.validation,
        code: 'already_member',
      );
      await show(tester, hosted(), invites: true);
      await press(tester, 'Invite, Maya');
      expect(find.text('Going'), findsOneWidget);
    });

    testWidgets('explains an empty list', (tester) async {
      host.connected = const [];
      await show(tester, hosted(), invites: true);
      expect(find.text('No connections yet'), findsOneWidget);
    });
  });

  testWidgets('offers another try, and ends the session', (tester) async {
    host.listFailure = const AppException(AppFailure.networkUnavailable);
    await show(tester, hosted());
    host.listFailure = null;
    await tap(tester, 'Try again');
    expect(find.text('Sita'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    host.listFailure = const AppException(AppFailure.unauthorized);
    await show(tester, hosted());
    expect(sessionsEnded, greaterThan(0));
  });

  for (final look in looks) {
    testWidgets('every list fits ${look.name}', (tester) async {
      for (final first in MemberStatus.values) {
        await tester.pumpWidget(const SizedBox());
        await show(tester, hosted(going: 6), first: first, look: look);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await show(tester, hosted(), invites: true, look: look);
      expect(tester.takeException(), isNull);
    });
  }
}
