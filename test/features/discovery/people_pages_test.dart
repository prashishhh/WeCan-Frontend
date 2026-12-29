import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/people/cards/connected_page.dart';
import 'package:we_can/features/discovery/presentation/people/filter/people_filter_page.dart';
import 'package:we_can/features/discovery/presentation/people/find_person_page.dart';
import 'package:we_can/features/discovery/presentation/people/people_page.dart';
import 'package:we_can/features/discovery/presentation/people/person/person_page.dart';
import 'package:we_can/features/discovery/presentation/people/requests/connection_requests_page.dart';

import 'fake_item_repository.dart';
import 'fake_people_repository.dart';
import 'now_samples.dart' show unusedDetails;
import 'page_harness.dart';
import 'people_samples.dart';

AppException _refused(String code, {int status = 409}) =>
    AppException(AppFailure.validation, statusCode: status, code: code);

const _offline = AppException(AppFailure.networkUnavailable);

void main() {
  late FakePeopleRepository people;
  late FakeConnectionRepository connections;
  late FakeItemRepository items;
  late FakePeopleViewStore store;
  late List<String> events;

  setUpAll(loadFonts);

  setUp(() {
    people = FakePeopleRepository();
    connections = FakeConnectionRepository();
    items = FakeItemRepository(unusedDetails);
    store = FakePeopleViewStore();
    events = [];
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) => showPage(
    tester,
    // The People tab stands in the shell, which has the scaffold.
    page is PeoplePage ? Scaffold(body: page) : page,
    isDark: isDark,
    scale: scale,
    size: size,
    overrides: peopleOverrides(
      people: people,
      connections: connections,
      items: items,
      store: store,
    ),
  );

  void open(HomeDestination destination) => events.add(switch (destination) {
    ItemDestination(:final item) => 'person ${item.id}',
    RefDestination(:final ref) => 'person ${ref.id}',
    ChatDestination(:final conversationId) => conversationId,
    ConnectedDestination(:final name, :final conversationId) =>
      'connected $name $conversationId',
    _ => '${destination.runtimeType}',
  });

  void end() => events.add('ended');
  void close() => events.add('close');

  PeoplePage peoplePage() => PeoplePage(onOpen: open, onSessionEnded: end);
  PersonPage personPage() => PersonPage(
    userId: 'kiran',
    onOpen: open,
    onClose: close,
    onSessionEnded: end,
  );
  ConnectionRequestsPage requestsPage() => ConnectionRequestsPage(
    onOpen: open,
    onLookAtPeople: () => events.add('people'),
    onBack: close,
    onSessionEnded: end,
  );
  FindPersonPage findPage() =>
      FindPersonPage(onOpen: open, onClose: close, onSessionEnded: end);
  PeopleFilterPage filterPage() => PeopleFilterPage(onClose: close);

  Future<void> tap(WidgetTester tester, String label) async {
    final what = find.text(label).last;
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final what = find.bySemanticsLabel(label).last;
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  /// Part of a line that has letters of several kinds.
  Finder words(String text) => find.textContaining(text, findRichText: true);

  group('The list', () {
    testWidgets('leads with what both like, and opens the person', (
      tester,
    ) async {
      people.pages = [
        [samplePerson('Kiran')],
      ];
      await show(tester, peoplePage());
      expect(find.text('What you both like'), findsOneWidget);
      expect(words('In your city'), findsOneWidget);
      await tap(tester, 'Trekking and cooking');
      expect(events, ['person kiran']);
    });

    testWidgets('sends a request with a note', (tester) async {
      people.pages = [
        [samplePerson('Kiran')],
      ];
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      await tester.enterText(find.byType(TextField), '  Hello there ');
      await tester.pump();
      await tap(tester, 'Send request');
      expect(connections.log, ['send kiran: Hello there']);
      expect(find.text('Connect'), findsNothing);
      expect(find.text('Request sent'), findsWidgets);
    });

    testWidgets('keeps a note with contact details in it', (tester) async {
      people.pages = [
        [samplePerson('Kiran')],
      ];
      connections.changeFailure = _refused(
        'contact_details_not_allowed',
        status: 400,
      );
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      await tester.enterText(find.byType(TextField), 'Call me: 98');
      await tester.pump();
      await tap(tester, 'Send request');
      expect(find.text('Call me: 98'), findsOneWidget);
      expect(
        find.text(
          'Leave out phone numbers, emails and links. You can share them in '
          'the chat after you connect.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('never says why somebody cannot be asked', (tester) async {
      people.pages = [
        [samplePerson('Kiran')],
      ];
      connections.changeFailure = _refused('request_too_soon');
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      await tap(tester, 'Send request');
      expect(find.text("You can't ask right now"), findsOneWidget);
      expect(find.textContaining('declin'), findsNothing);
    });

    testWidgets('has the right step for each person', (tester) async {
      people.pages = [
        [
          samplePerson('Asha', contact: ContactState.requestSent),
          samplePerson('Nima', contact: ContactState.requestReceived),
          samplePerson('Riya', contact: ContactState.connected),
        ],
      ];
      connections.all = [sampleConnection('Riya')];
      await show(tester, peoplePage());
      expect(find.text('Request sent'), findsOneWidget);
      await tapLabel(tester, 'Answer Nima');
      await tapLabel(tester, 'Chat with Riya');
      expect(events, ['person nima', 'chat-riya']);
    });

    testWidgets('takes whoever is blocked away', (tester) async {
      people.pages = [
        [samplePerson('Kiran'), samplePerson('Asha')],
      ];
      await show(tester, peoplePage());
      await tapLabel(tester, 'More about Kiran');
      await tap(tester, 'Block');
      expect(items.changes, isEmpty);
      await tap(tester, 'Block');
      expect(items.changes, ['block kiran']);
      expect(words('Kiran, 24'), findsNothing);
      expect(words('Asha, 24'), findsOneWidget);
    });

    testWidgets('says what helps when there is nobody or no answer', (
      tester,
    ) async {
      await show(tester, peoplePage());
      expect(find.text('Nobody here yet'), findsOneWidget);
      await tap(tester, 'See your requests');
      expect(events, ['PeopleRequestsDestination']);

      for (final (failure, title) in [
        (_offline, 'You are offline'),
        (_refused('profile_incomplete'), 'First, a little about you'),
        (
          const AppException(
            AppFailure.rateLimited,
            retryAfter: Duration(minutes: 5),
          ),
          'That is all for now',
        ),
      ]) {
        people.listFailure = failure;
        await tester.pumpWidget(const SizedBox());
        await show(tester, peoplePage());
        expect(find.text(title), findsOneWidget);
      }
    });

    testWidgets('ends when the session did', (tester) async {
      people.listFailure = const AppException(AppFailure.unauthorized);
      await show(tester, peoplePage());
      expect(events, ['ended']);
    });
  });

  group('Cards', () {
    setUp(() {
      store.view = PeopleView.cards;
      people.decks = [
        [
          for (final name in ['Kiran', 'Asha', 'Priya', 'Bikash', 'Nima'])
            samplePerson(name),
        ],
      ];
    });

    testWidgets('are not offered while the backend has them off', (
      tester,
    ) async {
      people
        ..cardsAreOn = false
        ..pages = [
          [samplePerson('Kiran')],
        ];
      await show(tester, peoplePage());
      expect(find.text('Cards'), findsNothing);
      expect(find.text('What you both like'), findsOneWidget);
      expect(people.cardLoads, 0);
    });

    testWidgets('keep the way of looking for the next time', (tester) async {
      await show(tester, peoplePage());
      expect(people.filters, isEmpty);
      await tap(tester, 'List');
      expect(store.view, PeopleView.list);
      await tap(tester, 'Cards');
      expect(store.view, PeopleView.cards);
    });

    testWidgets('say only that the choice was saved', (tester) async {
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      expect(people.log, ['connect kiran']);
      expect(find.text('Saved'), findsOneWidget);
      await tap(tester, 'Not now');
      expect(people.log.last, 'notNow asha');
      expect(words('Priya'), findsOneWidget);
      await tap(tester, 'Undo');
      expect(people.log.last, 'undo asha');
      expect(find.text('Saved'), findsNothing);
      expect(words('Asha'), findsOneWidget);
    });

    testWidgets('can be swiped', (tester) async {
      await show(tester, peoplePage());
      final card = words('Kiran');
      await tester.drag(card, const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(people.log, isEmpty);
      await tester.drag(card, const Offset(250, 0));
      await tester.pumpAndSettle();
      await tester.drag(words('Asha'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(people.log, ['connect kiran', 'notNow asha']);
    });

    testWidgets('tell when both want to connect', (tester) async {
      people.connection = (connectionId: 'c1', conversationId: 'chat-1');
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      expect(events, ['connected Kiran chat-1']);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('come back when the choice was not kept', (tester) async {
      people.choiceFailure = _offline;
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      expect(words('Kiran'), findsOneWidget);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('skip whoever is gone without a word', (tester) async {
      people.choiceFailure = const AppException(AppFailure.notFound);
      await show(tester, peoplePage());
      await tap(tester, 'Connect');
      expect(words('Asha'), findsOneWidget);
      expect(find.text('Not available'), findsNothing);
    });

    testWidgets('load more before they run out, and end', (tester) async {
      people.decks.add([samplePerson('Nima'), samplePerson('Suman')]);
      await show(tester, peoplePage());
      expect(people.cardLoads, 1);
      for (var index = 0; index < 6; index++) {
        await tap(tester, 'Not now');
      }
      // Nima was sent twice and has one card.
      expect(people.log.last, 'notNow suman');
      expect(find.text('Nobody new'), findsOneWidget);
      await tap(tester, 'Go to the list');
      expect(store.view, PeopleView.list);
    });
  });

  group('Connections', () {
    testWidgets('are apart when they are new', (tester) async {
      connections.all = [
        sampleConnection('Suman', days: 2),
        sampleConnection('Riya', days: 40),
        sampleConnection('Anil', days: 60, isHidden: true),
      ];
      await show(tester, peoplePage());
      await tap(tester, 'Yours');
      expect(find.text('New this week'), findsOneWidget);
      expect(find.text('Since Friday'), findsOneWidget);
      expect(find.text('Everyone'), findsOneWidget);
      await tapLabel(tester, 'Chat with Riya');
      await tap(tester, 'Riya');
      // Whoever hides their profile has no page to open.
      await tester.tap(find.text('Anil'), warnIfMissed: false);
      expect(events, ['chat-riya', 'person riya']);
    });

    testWidgets('end only after asking', (tester) async {
      connections.all = [sampleConnection('Riya', days: 40)];
      await show(tester, peoplePage());
      await tap(tester, 'Yours');
      await tapLabel(tester, 'More about Riya');
      await tap(tester, 'Remove connection');
      expect(connections.log, isEmpty);
      connections.all = [];
      await tap(tester, 'Remove connection');
      expect(connections.log, ['remove c-riya']);
      expect(find.text('Nobody yet'), findsOneWidget);
    });
  });

  group('A person', () {
    testWidgets('can be asked, and the request taken back', (tester) async {
      people.profiles = [sampleProfile(samplePerson('Kiran'))];
      await show(tester, personPage());
      expect(find.text('New in town.'), findsOneWidget);
      expect(find.text('Chess'), findsOneWidget);
      await tap(tester, 'Connect');
      await tap(tester, 'Send request');
      expect(find.text('Connect'), findsNothing);
      await tap(tester, 'Take it back');
      await tap(tester, 'Take back');
      expect(connections.log, ['send kiran', 'cancel r-kiran']);
      expect(find.text('Connect'), findsOneWidget);
    });

    testWidgets('who asked is answered here', (tester) async {
      people.profiles = [
        sampleProfile(
          samplePerson(
            'Kiran',
            contact: ContactState.requestReceived,
            contactId: 'r1',
          ),
          request: (introduction: 'A trek?', expiresAt: harnessNow),
        ),
      ];
      await show(tester, personPage());
      expect(find.text('Kiran would like to connect'), findsOneWidget);
      expect(find.text('A trek?'), findsOneWidget);
      await tap(tester, 'No thanks');
      expect(connections.log, isEmpty);
      await tap(tester, 'Keep the request');
      expect(connections.log, isEmpty);
      await tap(tester, 'Accept');
      expect(connections.log, ['accept r1']);
      expect(events, ['connected Kiran chat-r1']);
      expect(find.text('A trek?'), findsNothing);
      expect(find.text('Open chat'), findsOneWidget);
    });

    testWidgets('says no only after asking', (tester) async {
      people.profiles = [
        sampleProfile(
          samplePerson(
            'Kiran',
            contact: ContactState.requestReceived,
            contactId: 'r1',
          ),
        ),
      ];
      await show(tester, personPage());
      await tap(tester, 'No thanks');
      await tap(tester, 'No thanks');
      expect(connections.log, ['decline r1']);
      expect(find.text('Connect'), findsOneWidget);
    });

    testWidgets('has one answer when they are hidden or gone', (tester) async {
      await show(tester, personPage());
      expect(find.text('This profile is not available'), findsOneWidget);
      await tap(tester, 'Back to People');
      expect(events, ['close']);
    });

    testWidgets('can be reported, one photo as well', (tester) async {
      people.profiles = [sampleProfile(samplePerson('Kiran'))];
      await show(tester, personPage());
      await tapLabel(tester, 'More about Kiran');
      await tap(tester, 'Report');
      await tap(tester, 'Harassment');
      // The thanks go away before the next step.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(195, 200));
      await tester.pumpAndSettle();
      expect(find.text('1 of 2'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('2 of 2'), findsOneWidget);
      await tap(tester, 'Report this photo');
      await tap(tester, 'Harassment');
      expect(items.changes, [
        'report person kiran: harassment',
        'report photo photo-2: harassment',
      ]);
    });

    testWidgets('is closed after a block', (tester) async {
      people.profiles = [sampleProfile(samplePerson('Kiran'))];
      await show(tester, personPage());
      await tapLabel(tester, 'More about Kiran');
      await tap(tester, 'Block');
      await tap(tester, 'Block');
      expect(items.changes, ['block kiran']);
      expect(events, ['close']);
    });
  });

  group('Requests', () {
    testWidgets('lead with the note and say how long is left', (tester) async {
      connections.received = [
        sampleRequest(
          'Kiran',
          note: 'A trek?',
          ago: const Duration(days: 12, hours: 3),
        ),
        sampleRequest('Nima', ago: const Duration(days: 13, hours: 3)),
      ];
      await show(tester, requestsPage());
      expect(find.text('A trek?'), findsOneWidget);
      expect(words('2 days left'), findsOneWidget);
      expect(find.text('Would like to connect'), findsOneWidget);
      expect(words('Last day'), findsOneWidget);
      await tap(tester, 'Accept');
      expect(connections.log, ['accept r-nima']);
      expect(events, ['connected Nima chat-r-nima']);
    });

    testWidgets('a note can be reported', (tester) async {
      connections.received = [sampleRequest('Kiran', note: 'Rude')];
      await show(tester, requestsPage());
      await tapLabel(tester, 'More about Kiran');
      await tap(tester, 'Report this note');
      await tap(tester, 'Harassment');
      expect(items.changes, ['report request r-kiran: harassment']);
    });

    testWidgets('that were sent can be taken back', (tester) async {
      connections.sent = [
        sampleRequest('Asha'),
        sampleRequest('Priya', note: 'Hi', ago: const Duration(days: 2)),
        sampleRequest('Bikash', ago: const Duration(days: 9)),
      ];
      await show(tester, requestsPage());
      expect(find.text('No requests now'), findsOneWidget);
      await tap(tester, 'Sent');
      expect(words('Sent today'), findsOneWidget);
      expect(words('Sent on Friday'), findsOneWidget);
      expect(words('Sent on 18 December'), findsOneWidget);
      connections.sent = [];
      await tap(tester, 'Take back');
      expect(connections.log, isEmpty);
      await tap(tester, 'Take back');
      expect(connections.log, ['cancel r-bikash']);
      expect(find.text('Nothing waiting'), findsOneWidget);
    });

    testWidgets('that ran out meanwhile leave the page', (tester) async {
      connections.received = [sampleRequest('Kiran', note: 'A trek?')];
      await show(tester, requestsPage());
      connections
        ..received = []
        ..changeFailure = _refused('request_closed');
      await tap(tester, 'Accept');
      expect(find.text('This request is no longer open.'), findsOneWidget);
      expect(find.text('No requests now'), findsOneWidget);
      expect(events, isEmpty);
    });
  });

  group('Finding somebody', () {
    testWidgets('looks only when asked to', (tester) async {
      people.profiles = [sampleProfile(samplePerson('Kiran'))];
      await show(tester, findPage());
      await tester.enterText(find.byType(TextField), '@kira');
      await tester.pumpAndSettle();
      expect(people.tried, isEmpty);
      await tap(tester, 'Find');
      expect(find.text('Nobody found with this username.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'kiran');
      await tester.pumpAndSettle();
      await tap(tester, 'Find');
      expect(people.tried, ['kira', 'kiran']);
      await tap(tester, 'See profile');
      expect(events, ['person kiran']);
    });
  });

  group('Every page fits', () {
    for (final look in looks) {
      Future<void> fits(WidgetTester tester, Widget page) async {
        await tester.pumpWidget(const SizedBox());
        await show(
          tester,
          page,
          isDark: look.isDark,
          scale: look.scale,
          size: look.size,
        );
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }

      testWidgets(look.name, (tester) async {
        final kiran = samplePerson(
          'Kiran',
          contact: ContactState.requestReceived,
          contactId: 'r1',
        );
        people
          ..pages = [
            [kiran, samplePerson('Asha', shared: [])],
          ]
          ..decks = [
            [samplePerson('Kiran'), samplePerson('Asha')],
          ]
          ..profiles = [
            sampleProfile(
              kiran,
              request: (introduction: 'A trek?', expiresAt: harnessNow),
            ),
          ];
        connections
          ..received = [
            sampleRequest('Kiran', note: 'A long note about trails. ' * 7),
          ]
          ..all = [
            sampleConnection('Suman'),
            sampleConnection('Riya', days: 40),
          ];
        await fits(tester, peoplePage());
        await fits(tester, personPage());
        await fits(tester, requestsPage());
        await fits(tester, findPage());
        await fits(tester, filterPage());
        await fits(
          tester,
          ConnectedPage(
            news: const ConnectedDestination(
              name: 'Kiran',
              conversationId: 'c',
              shared: 'trekking and cooking',
            ),
            onSayHello: close,
            onClose: close,
          ),
        );
        await tester.pumpWidget(const SizedBox());
        store.view = PeopleView.cards;
        await fits(tester, peoplePage());
        await tap(tester, 'Yours');
        expect(tester.takeException(), isNull);
      });
    }
  });
}
