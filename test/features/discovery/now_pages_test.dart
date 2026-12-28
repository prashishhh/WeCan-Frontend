import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/widgets/inputs/time_dial.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/now/free_now_page.dart';
import 'package:we_can/features/discovery/presentation/now/free_person_page.dart';
import 'package:we_can/features/discovery/presentation/now/invitation_page.dart';
import 'package:we_can/features/discovery/presentation/now/invitations_page.dart';
import 'package:we_can/features/discovery/presentation/now/now_page.dart';

import 'fake_item_repository.dart';
import 'fake_now_repository.dart';

const _area = Area(code: 'bharatpur', name: 'Bharatpur', district: 'Chitwan');

/// The item page's part of the fake is not used here.
final _unused = PersonDetails(
  item: const Person(
    id: 'nobody',
    displayName: '',
    area: _area,
    sameArea: true,
    sharedInterests: [],
  ),
  bio: '',
  interests: const [],
  languages: const [],
  contact: ContactState.none,
);

AppException _refused(String code) =>
    AppException(AppFailure.validation, statusCode: 409, code: code);

void main() {
  // 10:00 on Sunday 27 December in Nepal.
  final now = DateTime.utc(2026, 12, 27, 4, 15);
  late DateTime clock;
  late List<String> events;
  late FakeNowRepository repository;
  late FakeItemRepository safety;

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
    events = [];
    repository = FakeNowRepository(const OwnNow(area: _area));
    safety = FakeItemRepository(_unused);
  });

  NowSession session({
    NowStatus status = NowStatus.active,
    int waiting = 0,
    String? matchedName,
  }) => NowSession(
    id: 'own',
    status: status,
    endsAt: now.add(const Duration(hours: 1)),
    category: 'Food',
    waitingInvitations: waiting,
    matchedName: matchedName,
  );

  FreePerson person(String name, {int minutes = 95, String note = ''}) =>
      FreePerson(
        sessionId: 's-$name',
        userId: 'u-$name',
        name: name,
        category: const Choice(code: 'food', name: 'Food'),
        area: _area,
        note: note,
        endsAt: now.add(Duration(minutes: minutes)),
      );

  final invitation = NowInvitation(
    id: 'i1',
    userId: 'u-Kiran',
    name: 'Kiran',
    note: 'A walk?',
    endsAt: now.add(const Duration(hours: 1)),
  );

  Future<void> show(
    WidgetTester tester,
    Widget page, {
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
          clockProvider.overrideWithValue(() => clock),
          nowRepositoryProvider.overrideWithValue(repository),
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
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  VoidCallback note(String event) =>
      () => events.add(event);

  NowPage nowPage() => NowPage(
    onClose: note('close'),
    onSeeOthers: note('others'),
    onOpenInvitations: note('invitations'),
    onOpenChat: note('chat'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  FreeNowPage freeNowPage() => FreeNowPage(
    onOpen: (person) => events.add('open ${person.name}'),
    onBack: note('back'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  FreePersonPage personPage(FreePerson person) => FreePersonPage(
    person: person,
    onClose: note('close'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  InvitationsPage invitationsPage() => InvitationsPage(
    onOpen: (invitation) => events.add('open ${invitation.name}'),
    onBack: note('back'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  InvitationPage invitationPage() => InvitationPage(
    invitation: invitation,
    onClose: note('close'),
    onOpenChat: note('chat'),
    onFinishProfile: note('profile'),
    onSessionEnded: note('ended'),
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  group('every page fits', () {
    for (final (name, theme, scale, size) in [
      ('light', AppTheme.light, 1.0, const Size(390, 844)),
      ('dark', AppTheme.dark, 1.0, const Size(390, 844)),
      ('small phone', AppTheme.light, 1.0, const Size(320, 568)),
      ('large text', AppTheme.light, 2.0, const Size(320, 640)),
      ('largest text', AppTheme.light, 3.1, const Size(390, 844)),
      ('tablet', AppTheme.light, 1.0, const Size(1024, 768)),
    ]) {
      testWidgets(name, (tester) async {
        final long = List.filled(14, 'long words').join(' ');
        repository
          ..people = {
            null: ListPage([person('Riya', note: long)]),
          }
          ..waiting = [invitation];
        for (final (answer, page) in [
          (const OwnNow(area: _area), nowPage()),
          for (final status in NowStatus.values)
            (
              OwnNow(
                area: _area,
                session: session(
                  status: status,
                  waiting: 2,
                  matchedName: 'Kiran',
                ),
                choices: NowChoices(note: long),
              ),
              nowPage(),
            ),
          (const OwnNow(area: null), freeNowPage()),
          (const OwnNow(area: null), personPage(person('Riya', note: long))),
          (const OwnNow(area: null), invitationsPage()),
          (const OwnNow(area: null), invitationPage()),
        ]) {
          repository.answer = answer;
          await tester.pumpWidget(const SizedBox());
          await show(tester, page, theme: theme, textScale: scale, size: size);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  group('saying that one is free', () {
    testWidgets('sends what was chosen and closes', (tester) async {
      await show(tester, nowPage());
      expect(find.text('until 11:00 AM'), findsOneWidget);

      // The left of the ring is an hour and a half.
      final dial = tester.getRect(find.byType(TimeDial));
      await tester.tapAt(dial.centerLeft + const Offset(8, 0));
      await tester.pumpAndSettle();
      expect(find.text('1½ hours'), findsOneWidget);
      expect(find.text('until 11:30 AM'), findsOneWidget);

      await tap(tester, 'Music');
      await tester.enterText(find.byType(TextField), ' By the river. ');
      await tap(tester, 'People in Bharatpur see it');
      expect(find.text('Only your connections see it'), findsOneWidget);
      await tap(tester, "I'm free");

      final sent = repository.started!;
      expect(sent.minutes, 90);
      expect(sent.category, 'music');
      expect(sent.note, 'By the river.');
      expect(sent.audience, NowAudience.connections);
      expect(events, ['close']);
    });

    testWidgets('the ring follows a finger and never jumps over the top', (
      tester,
    ) async {
      await show(tester, nowPage());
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

    testWidgets('the ring is a slider for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, nowPage());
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
        area: _area,
        choices: NowChoices(minutes: 120, category: 'food', note: 'Old'),
      );
      await show(tester, nowPage());
      expect(find.text('2 hours'), findsOneWidget);
      expect(find.text('Old'), findsNothing);
      // Pressing the chosen category clears it.
      await tap(tester, 'Food');
      await tap(tester, "I'm free");
      expect(repository.started!.category, isNull);
    });

    testWidgets('keeps the note when it has to be changed', (tester) async {
      repository.changeFailure = _refused('contact_details_not_allowed');
      await show(tester, nowPage());
      await tester.enterText(find.byType(TextField), 'Call 9841234567');
      await tap(tester, "I'm free");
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
      await show(tester, nowPage());
      await tester.enterText(find.byType(TextField), 'a' * 200);
      await tester.pump();
      expect(find.text('140 / 140'), findsOneWidget);
    });

    testWidgets('asks to finish the profile first', (tester) async {
      repository.changeFailure = _refused('profile_incomplete');
      await show(tester, nowPage());
      await tap(tester, "I'm free");
      await tap(tester, 'Finish profile');
      expect(events, ['profile']);
    });

    testWidgets('works without categories, and shows a session that another '
        'phone started', (tester) async {
      repository.categoriesFailure = const AppException(AppFailure.timeout);
      await show(tester, nowPage());
      expect(find.text('Food'), findsNothing);
      repository
        ..answer = OwnNow(area: _area, session: session())
        ..changeFailure = _refused('now_already_active');
      await tap(tester, "I'm free");
      expect(find.text('Free until 11:00 AM'), findsOneWidget);
    });

    testWidgets('explains a page that does not load', (tester) async {
      repository.loadFailure = const AppException(
        AppFailure.networkUnavailable,
      );
      await show(tester, nowPage());
      expect(find.text("You're offline"), findsOneWidget);
      repository.loadFailure = null;
      await tap(tester, 'Try again');
      expect(find.text('How long are you free?'), findsOneWidget);
    });

    testWidgets('leaves when the account session ended', (tester) async {
      repository.loadFailure = const AppException(AppFailure.unauthorized);
      await show(tester, nowPage());
      expect(events, ['ended']);
    });
  });

  group('an open session', () {
    testWidgets('can be hidden, shown again and ended', (tester) async {
      repository
        ..answer = OwnNow(area: _area, session: session())
        ..next = OwnNow(
          area: _area,
          session: session(status: NowStatus.paused),
        );
      await show(tester, nowPage());
      await tap(tester, 'Hide me');
      expect(find.text('Paused'), findsOneWidget);
      repository.next = OwnNow(area: _area, session: session());
      await tap(tester, 'Show me again');
      expect(find.text('Free until 11:00 AM'), findsOneWidget);

      await tap(tester, 'End now');
      expect(repository.changes, ['pause own', 'resume own']);
      await tap(tester, 'End now');
      expect(repository.changes.last, 'end own');
      expect(events, ['close']);
    });

    testWidgets('leads to its invitations', (tester) async {
      repository.answer = OwnNow(area: _area, session: session(waiting: 2));
      await show(tester, nowPage());
      await tap(tester, '2 invitations');
      await tap(tester, "See who's free now");
      expect(events, ['invitations', 'others']);
    });

    testWidgets('becomes the form when its time is over', (tester) async {
      repository.answer = OwnNow(area: _area, session: session());
      await show(tester, nowPage());
      clock = now.add(const Duration(minutes: 61));
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('How long are you free?'), findsOneWidget);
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
      await show(tester, freeNowPage());
      expect(repository.asked, [null]);
      // Rows outside the screen are not built.
      expect(find.text('P19 is free now'), findsNothing);
      await tester.scrollUntilVisible(find.text('P19 is free now'), 400);
      await tester.pumpAndSettle();
      expect(repository.asked, [null, 'b']);
      await tester.scrollUntilVisible(find.text('P39 is free now'), 400);
      await tester.pumpAndSettle();
      expect(repository.asked, [null, 'b']);
      await tester.scrollUntilVisible(find.text('P19 is free now'), -300);
      expect(find.text('P19 is free now'), findsOneWidget);
    });

    testWidgets('a page that fails is asked for again only on request', (
      tester,
    ) async {
      repository.people = {
        null: ListPage([person('Riya')], nextCursor: 'b'),
        'b': ListPage([person('Nima')]),
      };
      repository.nextPageFails = true;
      await show(tester, freeNowPage());
      expect(find.text('Riya is free now'), findsOneWidget);
      expect(repository.asked, [null, 'b']);
      repository.nextPageFails = false;
      await tap(tester, 'Try again');
      expect(find.text('Nima is free now'), findsOneWidget);
    });

    testWidgets('stay on the page when a refresh fails', (tester) async {
      repository.people = {
        null: ListPage([person('Riya')]),
      };
      await show(tester, freeNowPage());
      repository.loadFailure = const AppException(AppFailure.server);
      await tester.fling(
        find.text('Riya is free now'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(repository.asked, hasLength(2));
      expect(find.text('Riya is free now'), findsOneWidget);
    });

    testWidgets('leave the list when their time is over', (tester) async {
      repository.people = {
        null: ListPage([person('Riya'), person('Priya', minutes: 1)]),
      };
      await show(tester, freeNowPage());
      expect(find.text('Food · 1 minute left'), findsOneWidget);
      clock = now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Priya is free now'), findsNothing);
      await tap(tester, 'Riya is free now');
      expect(events, ['open Riya']);
    });

    testWidgets('an empty list says so, and a new person is helped', (
      tester,
    ) async {
      await show(tester, freeNowPage());
      expect(
        find.text('Nobody is free right now. Look again in a while.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      repository.loadFailure = _refused('profile_incomplete');
      await show(tester, freeNowPage());
      await tap(tester, 'Finish profile');
      expect(events, ['profile']);
    });

    testWidgets('can be asked once', (tester) async {
      await show(tester, personPage(person('Riya', note: 'Cold brew.')));
      expect(find.text('Food · 1 hr 35 min left'), findsOneWidget);
      expect(find.text('Cold brew.'), findsOneWidget);
      expect(find.text('In Bharatpur'), findsOneWidget);
      await tap(tester, 'Invite Riya');
      expect(find.text('Invite sent'), findsOneWidget);
      await tap(tester, 'Invite sent');
      expect(repository.changes, ['invite s-Riya']);
    });

    testWidgets('an invitation from another phone counts as sent', (
      tester,
    ) async {
      repository.changeFailure = _refused('already_invited');
      await show(tester, personPage(person('Riya')));
      await tap(tester, 'Invite Riya');
      expect(find.text('Invite sent'), findsOneWidget);
    });

    testWidgets('can be reported for what they said, and blocked', (
      tester,
    ) async {
      await show(tester, personPage(person('Riya')));
      await tester.tap(find.bySemanticsLabel('Report or block'));
      await tester.pumpAndSettle();
      await tap(tester, 'Report');
      await tap(tester, 'Scam');
      expect(safety.changes, ['report session s-Riya: scam']);

      await tester.tap(find.bySemanticsLabel('Report or block'));
      await tester.pumpAndSettle();
      await tap(tester, 'Block');
      await tap(tester, 'Block');
      expect(safety.changes.last, 'block u-Riya');
      expect(events, ['close']);
    });

    testWidgets('cannot be asked after their time', (tester) async {
      await show(tester, personPage(person('Riya', minutes: -1)));
      await tap(tester, 'Not free any more');
      expect(repository.changes, isEmpty);
    });
  });

  group('an invitation', () {
    testWidgets('opens from the list', (tester) async {
      repository.waiting = [invitation];
      await show(tester, invitationsPage());
      await tap(tester, 'Kiran wants to meet');
      expect(events, ['open Kiran']);
    });

    testWidgets('leads to a chat after a yes', (tester) async {
      await show(tester, invitationPage());
      await tap(tester, 'Meet Kiran');
      expect(repository.changes, ['accept i1']);
      expect(find.text("You're meeting Kiran"), findsOneWidget);
      await tap(tester, 'Open chat');
      expect(events, ['chat']);
    });

    testWidgets('closes after a no', (tester) async {
      await show(tester, invitationPage());
      await tap(tester, 'No, thanks');
      expect(repository.changes, ['decline i1']);
      expect(events, ['close']);
    });

    testWidgets('waits while another one is accepted', (tester) async {
      repository.changeFailure = _refused('now_matched');
      await show(tester, invitationPage());
      await tap(tester, 'Meet Kiran');
      expect(
        find.text(
          'You already said yes to someone. Show yourself again first.',
        ),
        findsOneWidget,
      );
      expect(find.text('Meet Kiran'), findsOneWidget);
    });

    testWidgets('is reported as an invitation', (tester) async {
      await show(tester, invitationPage());
      await tester.tap(find.bySemanticsLabel('Report or block'));
      await tester.pumpAndSettle();
      await tap(tester, 'Report');
      await tap(tester, 'Harassment');
      expect(safety.changes, ['report invitation i1: harassment']);
    });
  });
}
