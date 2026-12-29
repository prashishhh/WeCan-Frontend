import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/design_system/widgets/inputs/time_dial.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/now/free_person_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_start_page.dart';
import 'package:we_can/features/discovery/presentation/now/request_page.dart';
import 'package:we_can/features/discovery/presentation/now/requests_page.dart';

import 'fake_discovery_repository.dart';
import 'fake_item_repository.dart';
import 'fake_list_repository.dart';
import 'fake_now_repository.dart';
import 'now_samples.dart';
import 'page_harness.dart';

/// The item page's part of the fake is not used here.
const _unused = PersonDetails(
  item: Person(
    id: 'nobody',
    displayName: '',
    area: nowArea,
    sameArea: true,
    sharedInterests: [],
  ),
  bio: '',
  interests: [],
  languages: [],
  contact: ContactState.none,
);

AppException _refused(String code) =>
    AppException(AppFailure.validation, statusCode: 409, code: code);

void main() {
  final now = harnessNow;
  final inAnHour = now.add(const Duration(hours: 1));
  late DateTime clock;
  late List<String> events;
  late FakeNowRepository repository;
  late FakeItemRepository items;
  late FakeListRepository lists;

  setUpAll(loadFonts);

  setUp(() {
    clock = now;
    events = [];
    repository = FakeNowRepository(const OwnNow(area: nowArea));
    items = FakeItemRepository(_unused);
    lists = FakeListRepository();
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) => showPage(
    tester,
    page,
    isDark: isDark,
    scale: scale,
    size: size,
    clock: () => clock,
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: nowArea)),
      ),
      nowRepositoryProvider.overrideWithValue(repository),
      itemRepositoryProvider.overrideWithValue(items),
      safetyRepositoryProvider.overrideWithValue(items),
      listRepositoryProvider.overrideWithValue(lists),
    ],
  );

  VoidCallback note(String event) =>
      () => events.add(event);

  NowPage nowPage() => NowPage(
    onOpenPerson: (free) => events.add('open ${free.person.name}'),
    onOpenItem: (item) => events.add('item ${item.id}'),
    onOpenRequests: note('requests'),
    onStart: note('start'),
    onOpenChat: (id) => events.add('chat $id'),
    onClose: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  NowStartPage startPage() => NowStartPage(
    onClose: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  FreePersonPage personPage({FreePerson? preview}) => FreePersonPage(
    sessionId: 's-Riya',
    preview: preview,
    onOpenProfile: (id) => events.add('profile of $id'),
    onSeeOthers: note('others'),
    onClose: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  RequestsPage requestsPage() => RequestsPage(
    onOpenProfile: (id) => events.add('profile of $id'),
    onOpenChat: (id) => events.add('chat $id'),
    onBack: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  RequestPage requestPage() => RequestPage(
    requestId: 'i-Kiran',
    onOpenProfile: (id) => events.add('profile of $id'),
    onOpenChat: (id) => events.add('chat $id'),
    onSeeOthers: note('others'),
    onBack: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> tick(WidgetTester tester, Duration time) async {
    clock = clock.add(time);
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
  }

  void showPeople(List<FreePerson> people) =>
      repository.people = {null: ListPage(people)};

  FreePerson person(
    String name, {
    int minutes = 95,
    String? note,
    NowContact contact = stranger,
  }) => freePerson(
    name,
    endsAt: now.add(Duration(minutes: minutes)),
    note: note,
    contact: contact,
  );

  OwnNow withSession(NowSession session) =>
      OwnNow(area: nowArea, session: session);

  group('every page fits', () {
    for (final look in [
      ...looks,
      (
        name: 'on a tablet',
        isDark: false,
        scale: 1.0,
        size: const Size(1024, 768),
      ),
    ]) {
      testWidgets(look.name, (tester) async {
        final long = List.filled(14, 'long words').join(' ');
        showPeople([person('Riya', note: long), person('Priya', note: '')]);
        repository
          ..received = [nowRequest('Kiran', endsAt: inAnHour, note: long)]
          ..sent = [
            nowRequest(
              'Nima',
              endsAt: inAnHour,
              direction: NowDirection.sent,
              isAccepted: true,
              note: long,
            ),
          ];
        final notFree = OwnNow(
          area: nowArea,
          choices: const NowChoices(intents: {NowIntent.friendship}),
          invitationsLeft: 3,
        );
        for (final (answer, page, steps) in [
          (notFree, nowPage(), const <String>[]),
          for (final status in [NowStatus.active, NowStatus.paused])
            (
              withSession(
                nowSession(endsAt: inAnHour, status: status, waiting: 2),
              ),
              nowPage(),
              const ['More time'],
            ),
          (
            withSession(nowSession(endsAt: inAnHour, meeting: 'Kiran')),
            nowPage(),
            const <String>[],
          ),
          (notFree, startPage(), const ['Next', 'Next']),
          (notFree, personPage(), const <String>[]),
          (notFree, requestsPage(), const ['Sent', "I can't come"]),
          (notFree, requestPage(), const <String>[]),
        ]) {
          repository.answer = answer;
          await tester.pumpWidget(const SizedBox());
          await show(
            tester,
            page,
            isDark: look.isDark,
            scale: look.scale,
            size: look.size,
          );
          expect(tester.takeException(), isNull);
          for (final step in steps) {
            await tap(tester, step);
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  });

  group('saying that one is free', () {
    setUp(
      () => repository.answer = const OwnNow(
        area: nowArea,
        choices: NowChoices(intents: {NowIntent.friendship}),
      ),
    );

    testWidgets('sends what was chosen and closes', (tester) async {
      await show(tester, startPage());
      await tester.enterText(find.byType(TextField), ' By the river. ');
      await tap(tester, 'Music');
      await tap(tester, 'Fitness');
      await tap(tester, 'Next');
      expect(find.text('until 11:00 AM'), findsOneWidget);

      // The left of the ring is an hour and a half.
      final dial = tester.getRect(find.byType(TimeDial));
      await tester.tapAt(dial.centerLeft + const Offset(8, 0));
      await tester.pumpAndSettle();
      expect(find.text('1½ hours'), findsOneWidget);
      expect(find.text('until 11:30 AM'), findsOneWidget);
      await tap(tester, 'My connections');
      await tap(tester, 'Next');

      // Others see exactly this, and nothing was sent yet.
      expect(find.text('By the river.'), findsOneWidget);
      expect(
        find.textContaining('Music, Friendship, Fitness', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('to your connections'), findsOneWidget);
      expect(repository.log, isEmpty);
      await tap(tester, "I'm free now");

      final sent = repository.started!;
      expect(sent.minutes, 90);
      expect(sent.category, 'music');
      expect(sent.intents, {NowIntent.friendship, NowIntent.fitness});
      expect(sent.note, 'By the river.');
      expect(sent.audience, NowAudience.connections);
      expect(sent.area, isNull);
      expect(events, ['close']);
    });

    testWidgets('needs one thing to look for', (tester) async {
      await show(tester, startPage());
      await tap(tester, 'Friendship');
      expect(
        find.textContaining('Choose at least one.', findRichText: true),
        findsOneWidget,
      );
      await tap(tester, 'Next');
      expect(find.byType(TimeDial), findsNothing);
    });

    testWidgets('goes back one step at a time and keeps the words', (
      tester,
    ) async {
      await show(tester, startPage());
      await tester.enterText(find.byType(TextField), 'Chess');
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      // The way back of the phone does the same as the button.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(TimeDial), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Chess'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      expect(events, ['close']);
    });

    testWidgets('the ring follows a finger and never jumps over the top', (
      tester,
    ) async {
      await show(tester, startPage());
      await tap(tester, 'Next');
      final dial = tester.getRect(find.byType(TimeDial));
      final finger = await tester.startGesture(
        dial.bottomCenter - const Offset(0, 8),
      );
      await finger.moveTo(dial.centerRight - const Offset(8, 0));
      await tester.pumpAndSettle();
      expect(find.text('30 min'), findsOneWidget);
      await finger.moveTo(dial.topCenter + const Offset(-20, 8));
      await tester.pumpAndSettle();
      expect(find.text('30 min'), findsOneWidget);
      await finger.up();
    });

    testWidgets('the ring stays under the finger, then rests at a stop', (
      tester,
    ) async {
      await show(tester, startPage());
      await tap(tester, 'Next');
      double turn() => tester
          .widget<TimeRing>(
            find.descendant(
              of: find.byType(TimeDial),
              matching: find.byType(TimeRing),
            ),
          )
          .fraction;
      final dial = tester.getRect(find.byType(TimeDial));
      Offset at(double turn) =>
          dial.center +
          Offset.fromDirection(
            2 * math.pi * turn - math.pi / 2,
            dial.width / 2 - 10,
          );
      final finger = await tester.startGesture(at(0.5));
      for (final share in [0.52, 0.55, 0.58, 0.61]) {
        await finger.moveTo(at(share));
        await tester.pump();
        expect(turn(), moreOrLessEquals(share, epsilon: 0.001));
      }
      expect(find.text('1 hour'), findsOneWidget);
      await finger.moveTo(at(0.64));
      await tester.pump();
      expect(find.text('1½ hours'), findsOneWidget);
      await finger.up();
      await tester.pumpAndSettle();
      expect(turn(), 0.75);
    });

    testWidgets('the ring is a slider for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, startPage());
      await tap(tester, 'Next');
      expect(
        tester.getSemantics(find.byType(TimeDial)),
        isSemantics(
          isSlider: true,
          label: "How long you're free",
          value: '1 hour',
          increasedValue: '1½ hours',
          decreasedValue: '30 min',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('starts with the last choices, but not the last note', (
      tester,
    ) async {
      repository.answer = const OwnNow(
        area: nowArea,
        choices: NowChoices(
          minutes: 120,
          category: 'food',
          note: 'Old',
          intents: {NowIntent.study},
          area: Area(code: 'pokhara', name: 'Pokhara', district: 'Kaski'),
        ),
      );
      await show(tester, startPage());
      expect(find.text('Old'), findsNothing);
      // Pressing the chosen category clears it.
      await tap(tester, 'Food');
      await tap(tester, 'Next');
      expect(find.text('2 hours'), findsOneWidget);
      expect(find.text('Pokhara'), findsOneWidget);
      await tap(tester, 'Next');
      expect(find.text('Up for studying together'), findsOneWidget);
      await tap(tester, "I'm free now");
      expect(repository.started!.category, isNull);
      expect(repository.started!.area?.code, 'pokhara');
    });

    testWidgets('leads back to a note that has to be changed', (tester) async {
      repository.changeFailure = _refused('contact_details_not_allowed');
      await show(tester, startPage());
      await tester.enterText(find.byType(TextField), 'Call 9841234567');
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      await tap(tester, "I'm free now");
      expect(
        find.text('Leave out phone numbers, email addresses and links.'),
        findsOneWidget,
      );
      expect(find.text('Call 9841234567'), findsOneWidget);
      expect(events, isEmpty);
    });

    testWidgets('a note cannot be longer than the backend allows', (
      tester,
    ) async {
      await show(tester, startPage());
      await tester.enterText(find.byType(TextField), 'a' * 200);
      await tester.pump();
      expect(find.text('140 of 140'), findsOneWidget);
    });

    testWidgets('asks to finish the profile first', (tester) async {
      repository.changeFailure = _refused('profile_incomplete');
      await show(tester, startPage());
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      await tap(tester, "I'm free now");
      await tap(tester, 'Finish profile');
      expect(events, ['profile']);
    });

    testWidgets('works without categories, and closes when another phone was '
        'faster', (tester) async {
      repository.categoriesFailure = const AppException(AppFailure.timeout);
      await show(tester, startPage());
      expect(find.text('Food'), findsNothing);
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour))
        ..changeFailure = _refused('now_already_active');
      await tap(tester, 'Next');
      await tap(tester, 'Next');
      await tap(tester, "I'm free now");
      expect(events, ['close']);
    });
  });

  group('the own session', () {
    testWidgets('is offered, and leads to the requests', (tester) async {
      showPeople([person('Riya')]);
      await show(tester, nowPage());
      await tap(tester, "I'm free");
      await tap(tester, 'Requests');
      expect(events, ['start', 'requests']);
    });

    testWidgets('can be hidden, shown again and ended', (tester) async {
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour, waiting: 2))
        ..next = withSession(
          nowSession(endsAt: inAnHour, status: NowStatus.paused),
        );
      await show(tester, nowPage());
      expect(find.text('Until 11:00 AM'), findsOneWidget);
      expect(find.text('2 requests'), findsOneWidget);
      await tap(tester, 'Pause');
      expect(find.text('Hidden'), findsOneWidget);
      repository.next = withSession(nowSession(endsAt: inAnHour));
      await tap(tester, 'Continue');
      expect(find.text('Until 11:00 AM'), findsOneWidget);

      repository.next = const OwnNow(area: nowArea);
      await tap(tester, 'End');
      expect(repository.log, ['pause own', 'resume own']);
      await tap(tester, 'End');
      expect(repository.log.last, 'end own');
      expect(find.text('Free right now?'), findsOneWidget);
    });

    testWidgets('gets more time, as its whole length', (tester) async {
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour))
        ..next = withSession(
          nowSession(
            endsAt: inAnHour.add(const Duration(hours: 1)),
            minutes: 120,
          ),
        );
      await show(tester, nowPage());
      await tap(tester, 'More time');
      expect(find.text('until 11:30 AM'), findsOneWidget);
      await tap(tester, '+1 hour');
      expect(find.text('until 12:00 PM'), findsOneWidget);
      await tap(tester, 'Add this time');
      expect(repository.log, ['extend own to 120']);
      // Two hours is the longest.
      expect(find.text('More time'), findsNothing);
    });

    testWidgets('a time that another phone added loads again', (tester) async {
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour))
        ..changeFailure = _refused('now_not_longer');
      await show(tester, nowPage());
      await tap(tester, 'More time');
      repository.answer = withSession(
        nowSession(
          endsAt: inAnHour.add(const Duration(minutes: 30)),
          minutes: 90,
        ),
      );
      await tap(tester, 'Add this time');
      expect(find.text('Until 11:30 AM'), findsOneWidget);
    });

    testWidgets('is offered again when its time is over', (tester) async {
      repository.answer = withSession(nowSession(endsAt: inAnHour));
      await show(tester, nowPage());
      await tick(tester, const Duration(minutes: 61));
      expect(find.text('Free right now?'), findsOneWidget);
    });

    testWidgets('leads to the chat, and says when the plan was cancelled', (
      tester,
    ) async {
      repository.answer = withSession(
        nowSession(endsAt: inAnHour, meeting: 'Kiran'),
      );
      await show(tester, nowPage());
      expect(find.text('Meeting Kiran'), findsOneWidget);
      expect(
        find.text('Meet in a public place, and tell a friend.'),
        findsOneWidget,
      );
      await tap(tester, 'Open chat');
      expect(events, ['chat c1']);

      repository
        ..answer = withSession(
          nowSession(endsAt: inAnHour, status: NowStatus.paused),
        )
        ..signal();
      await tester.pumpAndSettle();
      expect(find.text('Your plan with Kiran was cancelled'), findsOneWidget);
      repository.next = withSession(nowSession(endsAt: inAnHour));
      await tap(tester, 'Show me again');
      expect(repository.log, ['resume own']);
      expect(find.textContaining('cancelled'), findsNothing);

      // Nobody is asked about a meeting that did not happen.
      await tick(tester, const Duration(minutes: 61));
      expect(find.textContaining('Did it go well'), findsNothing);
    });
  });

  group('after a meeting', () {
    testWidgets('asks once, and sends no answer', (tester) async {
      repository.answer = withSession(
        nowSession(endsAt: inAnHour, meeting: 'Kiran'),
      );
      await show(tester, nowPage());
      await tick(tester, const Duration(minutes: 61));
      expect(find.text('Did it go well with Kiran?'), findsOneWidget);
      await tap(tester, 'Yes');
      expect(find.textContaining('Did it go well'), findsNothing);
      expect(repository.log, isEmpty);
      expect(items.changes, isEmpty);
    });

    testWidgets('a no offers to report and block', (tester) async {
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour, meeting: 'Kiran'))
        ..next = const OwnNow(area: nowArea);
      await show(tester, nowPage());
      // Ending it early counts as the end of the meeting.
      await tap(tester, 'End');
      await tap(tester, 'End');
      await tap(tester, 'No');
      await tap(tester, 'Report Kiran');
      await tap(tester, 'Scam');
      expect(items.changes, ['report invitation i-Kiran: scam']);
      await tap(tester, 'No');
      await tap(tester, 'Block Kiran');
      await tap(tester, 'Block');
      expect(items.changes.last, 'block u-Kiran');
      expect(find.textContaining('Did it go well'), findsNothing);
    });

    testWidgets('also asks whoever was the guest', (tester) async {
      repository.sent = [
        nowRequest(
          'Nima',
          endsAt: inAnHour,
          direction: NowDirection.sent,
          isAccepted: true,
        ),
      ];
      await show(tester, nowPage());
      await tick(tester, const Duration(minutes: 61));
      await tap(tester, 'No');
      await tap(tester, 'Not now');
      expect(find.textContaining('Did it go well'), findsNothing);
    });
  });

  group('people who are free', () {
    testWidgets('load page by page, once each', (tester) async {
      List<FreePerson> people(int from) => [
        for (var i = from; i < from + ListPage.size; i++) person('P$i'),
      ];
      repository.people = {
        null: ListPage(people(0), nextCursor: 'b'),
        // Somebody moved from the first page to the second meanwhile.
        'b': ListPage([person('P19'), ...people(20)]),
      };
      await show(tester, nowPage());
      expect(repository.asked, [null]);
      // Rows outside the screen are not built.
      expect(find.text('Tea with P19'), findsNothing);
      await tester.scrollUntilVisible(find.text('Tea with P19'), 400);
      await tester.pumpAndSettle();
      expect(repository.asked, [null, 'b']);
      await tester.scrollUntilVisible(find.text('Tea with P39'), 400);
      await tester.pumpAndSettle();
      expect(repository.asked, [null, 'b']);
      await tester.scrollUntilVisible(find.text('Tea with P19'), -300);
      expect(find.text('Tea with P19'), findsOneWidget);
    });

    testWidgets('a page that fails is asked for again only on request', (
      tester,
    ) async {
      repository.people = {
        null: ListPage([person('Riya')], nextCursor: 'b'),
        'b': ListPage([person('Nima')]),
      };
      repository.nextPageFails = true;
      await show(tester, nowPage());
      expect(repository.asked, [null, 'b']);
      repository.nextPageFails = false;
      await tap(tester, 'Try again');
      expect(find.text('Tea with Nima'), findsOneWidget);
    });

    testWidgets('stay on the page when a refresh fails', (tester) async {
      showPeople([person('Riya')]);
      await show(tester, nowPage());
      repository.loadFailure = const AppException(AppFailure.server);
      await tester.fling(
        find.text('Tea with Riya'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(repository.asked, hasLength(2));
      expect(find.text('Tea with Riya'), findsOneWidget);
    });

    testWidgets('are read again once a minute, and only while the page is in '
        'front', (tester) async {
      showPeople([person('Riya')]);
      await show(tester, nowPage());
      showPeople([person('Nima'), person('Riya')]);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(repository.asked, hasLength(2));
      expect(find.text('Tea with Nima'), findsOneWidget);

      // A failure changes nothing on the page.
      repository.loadFailure = const AppException(AppFailure.timeout);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Tea with Nima'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final before = repository.asked.length;
      await tester.pump(const Duration(minutes: 2));
      expect(repository.asked, hasLength(before));
    });

    testWidgets('leave the list when their time is over', (tester) async {
      showPeople([person('Riya'), person('Priya', minutes: 1)]);
      await show(tester, nowPage());
      expect(find.text('1 min'), findsOneWidget);
      await tick(tester, const Duration(minutes: 2));
      expect(find.text('Tea with Priya'), findsNothing);
      await tap(tester, 'Ask to meet');
      expect(events, ['open Riya']);
    });

    testWidgets('are named by what they chose when they wrote nothing', (
      tester,
    ) async {
      showPeople([person('Riya', note: '')]);
      await show(tester, nowPage());
      expect(find.text('Up for food'), findsOneWidget);
    });

    testWidgets("an empty list offers today's activities", (tester) async {
      lists.items = [
        Activity(
          id: 'walk',
          title: 'Evening walk',
          startsAt: inAnHour,
          hostName: 'Asha',
          capacity: 8,
          going: 6,
        ),
      ];
      await show(tester, nowPage());
      expect(find.text('Nobody is free near you right now'), findsOneWidget);
      await tap(tester, 'Evening walk');
      expect(events, ['item walk']);
    });

    testWidgets('a problem says what helps', (tester) async {
      for (final (failure, words, button) in [
        (
          _refused('profile_incomplete'),
          'Finish your profile first',
          'Finish profile',
        ),
        (
          const AppException(AppFailure.networkUnavailable),
          "You're offline",
          'Try again',
        ),
        (
          const AppException(AppFailure.notFound),
          'Not available right now',
          null,
        ),
        (_refused('profile_hidden'), 'Show your profile to take part', null),
      ]) {
        repository.loadFailure = failure;
        await tester.pumpWidget(const SizedBox());
        await show(tester, nowPage());
        expect(find.text(words), findsOneWidget);
        // The bar would offer what cannot work now.
        expect(find.text("I'm free"), findsNothing);
        if (button != null) await tap(tester, button);
      }
      expect(events, ['profile']);
    });

    testWidgets('leaves when the account session ended', (tester) async {
      repository.loadFailure = const AppException(AppFailure.unauthorized);
      await show(tester, nowPage());
      expect(events, contains('ended'));
    });
  });

  group('one person', () {
    testWidgets('can be asked once, with a note', (tester) async {
      showPeople([person('Riya')]);
      await show(tester, personPage());
      expect(find.text('Tea with Riya'), findsOneWidget);
      expect(find.text('Food, Friendship'), findsOneWidget);
      expect(find.bySemanticsLabel('1 hr 35 min left'), findsOneWidget);
      // How many requests are left matters only when there are few.
      expect(find.textContaining('requests left'), findsNothing);
      await tester.enterText(find.byType(TextField), ' I bring cake ');
      await tap(tester, 'Ask to meet');
      expect(find.text('Asked'), findsOneWidget);
      await tap(tester, 'Asked');
      expect(repository.log, ['invite s-Riya: I bring cake']);
    });

    testWidgets('keeps a note that has to be changed', (tester) async {
      showPeople([person('Riya')]);
      repository.changeFailure = _refused('text_not_allowed');
      await show(tester, personPage());
      await tester.enterText(find.byType(TextField), 'Rude');
      await tap(tester, 'Ask to meet');
      expect(find.text('Rude'), findsOneWidget);
      expect(find.text('Ask to meet'), findsOneWidget);
    });

    testWidgets('a request from another phone counts as sent', (tester) async {
      showPeople([person('Riya')]);
      repository.changeFailure = _refused('already_invited');
      await show(tester, personPage());
      await tap(tester, 'Ask to meet');
      expect(find.text('Asked'), findsOneWidget);
    });

    testWidgets('says when few requests are left, and when none is', (
      tester,
    ) async {
      showPeople([person('Riya')]);
      repository.answer = const OwnNow(area: nowArea, invitationsLeft: 5);
      await show(tester, personPage());
      expect(find.textContaining('5 requests left.'), findsOneWidget);

      repository.answer = const OwnNow(area: nowArea, invitationsLeft: 0);
      await tester.pumpWidget(const SizedBox());
      await show(tester, personPage());
      expect(
        find.text('You have no requests left. Try again later.'),
        findsOneWidget,
      );
      await tap(tester, 'Ask to meet');
      expect(repository.log, isEmpty);
    });

    testWidgets('can be connected with, or answered', (tester) async {
      showPeople([person('Riya')]);
      await show(tester, personPage());
      await tap(tester, 'Connect');
      expect(items.changes, ['connect u-Riya']);

      showPeople([
        person(
          'Riya',
          contact: (state: ContactState.requestReceived, requestId: 'r1'),
        ),
      ]);
      await tester.pumpWidget(const SizedBox());
      await show(tester, personPage());
      await tap(tester, 'Answer');
      await tap(tester, 'Accept');
      expect(items.changes.last, 'accept r1');

      for (final (state, word) in [
        (ContactState.requestSent, 'Requested'),
        (ContactState.connected, null),
      ]) {
        showPeople([person('Riya', contact: (state: state, requestId: null))]);
        await tester.pumpWidget(const SizedBox());
        await show(tester, personPage());
        expect(find.text('Connect'), findsNothing);
        if (word != null) expect(find.text(word), findsOneWidget);
      }
    });

    testWidgets('can be reported for what they said, and blocked', (
      tester,
    ) async {
      showPeople([person('Riya')]);
      await show(tester, personPage());
      await tap(tester, 'Profile');
      await tap(tester, 'Report');
      await tap(tester, 'Scam');
      expect(items.changes, ['report session s-Riya: scam']);
      await tap(tester, 'Block');
      await tap(tester, 'Block');
      expect(items.changes.last, 'block u-Riya');
      expect(events, ['profile of u-Riya', 'close']);
    });

    testWidgets('cannot be asked after their time', (tester) async {
      showPeople([person('Riya', minutes: -1)]);
      await show(tester, personPage());
      await tap(tester, 'Not free any more');
      expect(repository.log, isEmpty);
    });

    testWidgets('is shown at once, and is gone when the server says so', (
      tester,
    ) async {
      await show(tester, personPage(preview: person('Riya')));
      expect(find.text('This is no longer available'), findsOneWidget);
      await tap(tester, "See who's free now");
      expect(events, ['others']);

      // Without a connection the page keeps what the list knew.
      repository.loadFailure = const AppException(AppFailure.timeout);
      await tester.pumpWidget(const SizedBox());
      await show(tester, personPage(preview: person('Riya')));
      expect(find.text('Tea with Riya'), findsOneWidget);
    });
  });

  group('requests', () {
    testWidgets('that were received can be answered', (tester) async {
      repository
        ..answer = withSession(nowSession(endsAt: inAnHour, waiting: 2))
        ..received = [
          nowRequest('Kiran', endsAt: inAnHour, note: 'A walk?'),
          nowRequest('Nima', endsAt: inAnHour),
        ];
      await show(tester, requestsPage());
      expect(
        find.textContaining('For “Up for food”', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('A walk?'), findsOneWidget);
      expect(find.text('Nima wants to meet'), findsOneWidget);
      expect(find.textContaining('they are not told'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Decline, Nima'));
      await tester.pumpAndSettle();
      repository.received = [
        nowRequest('Kiran', endsAt: inAnHour, isAccepted: true),
      ];
      await tester.tap(find.bySemanticsLabel('Accept, Kiran'));
      await tester.pumpAndSettle();
      expect(repository.log, ['decline i-Nima', 'accept i-Kiran']);
      expect(find.text('Accepted'), findsOneWidget);
      await tap(tester, 'Open chat');
      expect(events, ['chat c1']);
    });

    testWidgets('that were sent can be taken back', (tester) async {
      repository.sent = [
        nowRequest(
          'Nima',
          endsAt: inAnHour,
          direction: NowDirection.sent,
          note: 'Hello',
        ),
      ];
      await show(tester, requestsPage());
      expect(find.textContaining('Nobody has asked yet.'), findsOneWidget);
      await tap(tester, 'Sent');
      expect(find.text('Asked'), findsOneWidget);
      expect(find.text('Tea by the river?'), findsOneWidget);
      expect(find.text('You: Hello'), findsOneWidget);
      repository.sent = [];
      await tap(tester, 'Cancel');
      expect(repository.log, ['cancel i-Nima']);
      expect(find.text("You haven't asked anyone yet."), findsOneWidget);
    });

    testWidgets('an accepted plan is cancelled only after a question', (
      tester,
    ) async {
      repository.sent = [
        nowRequest(
          'Nima',
          endsAt: inAnHour,
          direction: NowDirection.sent,
          isAccepted: true,
        ),
      ];
      await show(tester, requestsPage());
      await tap(tester, 'Sent');
      await tap(tester, "I can't come");
      expect(find.text("Tell Nima you can't come?"), findsOneWidget);
      await tap(tester, 'Keep the plan');
      expect(repository.log, isEmpty);
      await tap(tester, "I can't come");
      await tap(tester, "I can't come");
      expect(repository.log, ['cancel i-Nima']);
    });

    testWidgets('wait while another one is accepted', (tester) async {
      repository
        ..received = [nowRequest('Kiran', endsAt: inAnHour)]
        ..changeFailure = _refused('now_matched');
      await show(tester, requestsPage());
      await tap(tester, 'Accept');
      expect(
        find.text('You already accepted someone. Show yourself again first.'),
        findsOneWidget,
      );
    });

    testWidgets('disappear with the time they were for', (tester) async {
      repository.received = [nowRequest('Kiran', endsAt: inAnHour)];
      await show(tester, requestsPage());
      await tick(tester, const Duration(minutes: 61));
      expect(find.text('Kiran wants to meet'), findsNothing);
    });

    testWidgets('can be reported', (tester) async {
      repository.received = [nowRequest('Kiran', endsAt: inAnHour)];
      await show(tester, requestsPage());
      await tester.tap(find.bySemanticsLabel('Report or block Kiran'));
      await tester.pumpAndSettle();
      await tap(tester, 'Report');
      await tap(tester, 'Scam');
      expect(items.changes, ['report invitation i-Kiran: scam']);
    });

    testWidgets('open alone from a notification, or say that they are over', (
      tester,
    ) async {
      repository.received = [
        nowRequest('Kiran', endsAt: inAnHour, note: 'A walk?'),
      ];
      await show(tester, requestPage());
      await tap(tester, 'A walk?');
      expect(events, ['profile of u-Kiran']);
      repository.received = [];
      await tap(tester, 'Accept');
      expect(find.text('This is no longer available'), findsOneWidget);
      await tap(tester, "See who's free now");
      expect(events.last, 'others');
    });
  });
}
