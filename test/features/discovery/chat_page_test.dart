import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

import 'fake_chat_repository.dart';
import 'fake_discovery_repository.dart';
import 'fake_item_repository.dart';
import 'fake_now_repository.dart';
import 'now_samples.dart';
import 'page_harness.dart';

/// 10:00 on Sunday 27 December in Nepal.
final _now = harnessNow;

Conversation _chat({
  bool canSend = true,
  DateTime? closesAt,
  bool hasPerson = true,
  List<ChatReason> reasons = const [ChatReason.nowInvitation],
  int unread = 0,
}) => Conversation(
  id: 'c1',
  person: hasPerson ? nowPerson('Kiran') : null,
  reasons: reasons,
  canSend: canSend,
  closesAt: closesAt,
  unread: unread,
);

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

const _offline = AppException(AppFailure.networkUnavailable);

void main() {
  late FakeChatRepository chats;
  late FakeNowRepository now;
  late FakeItemRepository items;
  late List<String> events;
  late DateTime clock;

  setUpAll(loadFonts);

  setUp(() {
    clock = _now;
    events = [];
    chats = FakeChatRepository(
      _chat(closesAt: _now.add(const Duration(hours: 25))),
      now: _now,
    );
    now = FakeNowRepository(const OwnNow(area: nowArea));
    items = FakeItemRepository(_unused);
  });

  Future<void> show(
    WidgetTester tester, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) => showPage(
    tester,
    ChatPage(
      conversationId: 'c1',
      onOpenProfile: (id) => events.add('profile of $id'),
      onBack: () => events.add('close'),
      onFinishProfile: () => events.add('profile'),
      onSessionEnded: () => events.add('ended'),
    ),
    isDark: isDark,
    scale: scale,
    size: size,
    clock: () => clock,
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: nowArea)),
      ),
      chatRepositoryProvider.overrideWithValue(chats),
      nowRepositoryProvider.overrideWithValue(now),
      itemRepositoryProvider.overrideWithValue(items),
      safetyRepositoryProvider.overrideWithValue(items),
    ],
  );

  /// The person's own session led to this chat.
  void meet(NowContact contact) => now.answer = OwnNow(
    area: nowArea,
    session: NowSession(
      id: 'own',
      status: NowStatus.matched,
      details: nowDetails(endsAt: _now.add(const Duration(hours: 1))),
      match: NowMatch(
        invitationId: 'i1',
        person: nowPerson('Kiran'),
        contact: contact,
        conversationId: 'c1',
      ),
    ),
  );

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
  }

  group('messages', () {
    testWidgets('show who wrote them, how the two met and the tip', (
      tester,
    ) async {
      chats
        ..add('Hi! Tea by the river?', at: _now)
        ..add('Yes, see you there', isMine: true, at: _now);
      await show(tester);

      expect(find.text('Kiran'), findsOneWidget);
      expect(find.text('Met through We Can Now'), findsOneWidget);
      expect(find.textContaining('Meet in a public place'), findsOneWidget);
      expect(find.text('Today, 10:00 AM'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Kiran, 10:00 AM: Hi! Tea by the river?'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('You, 10:00 AM: Yes, see you there'),
        findsOneWidget,
      );
      await tester.tap(find.text('Kiran'));
      expect(events, ['profile of u-Kiran']);
    });

    testWidgets('get a new time after an hour and on another day', (
      tester,
    ) async {
      chats
        ..add('One', at: _now.subtract(const Duration(days: 1)))
        ..add('Two', at: _now.subtract(const Duration(minutes: 90)))
        ..add('Three', at: _now.subtract(const Duration(minutes: 80)))
        ..add('Four', at: _now);
      await show(tester);
      expect(find.text('Yesterday, 10:00 AM'), findsOneWidget);
      expect(find.text('Today, 8:30 AM'), findsOneWidget);
      expect(find.text('Today, 8:40 AM'), findsNothing);
      expect(find.text('Today, 10:00 AM'), findsOneWidget);
    });

    testWidgets('are asked for when there are none', (tester) async {
      await show(tester);
      expect(find.text('Say hello.'), findsOneWidget);
    });

    testWidgets('appear live, and are marked as read once', (tester) async {
      chats
        ..chat = _chat(unread: 1)
        ..add('Hello');
      await show(tester);
      expect(chats.log, ['read 1']);

      chats
        ..pageSize = 2
        ..add('I')
        ..add('am')
        ..add('here')
        ..signal();
      await tester.pumpAndSettle();
      expect(find.text('here'), findsOneWidget);
      // Asked again until nothing was left.
      expect(chats.log.where((one) => one.startsWith('after')), [
        'after 1',
        'after 3',
      ]);
      expect(chats.log.last, 'read 4');
    });

    testWidgets('load older ones while scrolling up', (tester) async {
      for (var i = 1; i <= 70; i++) {
        chats.add('Message $i');
      }
      await show(tester);
      expect(find.text('Message 70'), findsOneWidget);
      expect(find.textContaining('Meet in a public'), findsNothing);

      final list = find.byType(ListView);
      await tester.fling(list, const Offset(0, 3000), 8000);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(chats.log, contains('before 41'));
      await tester.fling(list, const Offset(0, 6000), 8000);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.fling(list, const Offset(0, 6000), 8000);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('Message 1'), findsOneWidget);
      expect(find.textContaining('Meet in a public'), findsOneWidget);
    });

    testWidgets('say when older ones could not load', (tester) async {
      for (var i = 1; i <= 40; i++) {
        chats.add('Message $i');
      }
      chats.olderFailure = _offline;
      await show(tester);
      Future<void> up() async {
        await tester.drag(find.byType(ListView), const Offset(0, 5000));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      await up();
      await up();
      expect(chats.log.where((one) => one == 'before 11'), hasLength(1));
      chats.olderFailure = null;
      await tester.tap(find.textContaining("Couldn't load older"));
      await tester.pumpAndSettle();
      await up();
      expect(find.text('Message 1'), findsOneWidget);
    });

    testWidgets('of a deleted account have no text', (tester) async {
      chats
        ..chat = _chat(canSend: false, hasPerson: false, reasons: const [])
        ..all = [
          ChatMessage(id: 'm1', sequence: 1, isMine: false, sentAt: _now),
        ];
      await show(tester);
      expect(find.text('Deleted account'), findsOneWidget);
      expect(find.text('This message was deleted.'), findsOneWidget);
      expect(find.text('This chat is closed.'), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Report or block')), findsNothing);
    });
  });

  testWidgets('a group names its activity and who wrote what', (tester) async {
    chats
      ..chat = const Conversation(
        id: 'c1',
        isGroup: true,
        groupTitle: 'Board games night',
        canSend: true,
      )
      ..all = [
        for (final (index, name) in ['Riya', 'Riya', 'Suman'].indexed)
          ChatMessage(
            id: 'm$index',
            sequence: index + 1,
            isMine: false,
            sentAt: _now,
            text: 'Message $index',
            senderName: name,
          ),
      ];
    await show(tester);
    expect(find.text('Board games night'), findsOneWidget);
    expect(find.text('Riya'), findsOneWidget);
    expect(find.text('Suman'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
  });

  group('writing', () {
    testWidgets('shows a message at once and sends it', (tester) async {
      chats
        ..add('Hello')
        ..sending = Completer();
      await show(tester);
      expect(find.text('Send'), findsNothing);
      await tester.enterText(find.byType(TextField), '  See you  ');
      await tester.pump();
      await tester.tap(find.text('Send'));
      await tester.pump();
      expect(find.bySemanticsLabel('You, Sending: See you'), findsOneWidget);
      expect(find.text('Send'), findsNothing);

      chats.sending!.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('You, 10:00 AM: See you'), findsOneWidget);
      expect(chats.log, ['send See you']);
    });

    testWidgets('keeps the order, also with messages in between', (
      tester,
    ) async {
      chats
        ..add('Hello')
        ..sending = Completer();
      await show(tester);
      for (final text in ['One', 'Two']) {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump();
        await tester.tap(find.text('Send'));
        await tester.pump();
      }
      // The second waits for the first.
      expect(chats.attempts, hasLength(1));
      chats
        ..add('Meanwhile')
        ..signal();
      await tester.pump();
      chats.sending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Meanwhile'), findsOneWidget);
      double y(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(y('Hello'), lessThan(y('Meanwhile')));
      expect(y('Meanwhile'), lessThan(y('One')));
      expect(y('One'), lessThan(y('Two')));
    });

    testWidgets('sends a failed message again only when asked, as the same', (
      tester,
    ) async {
      chats.sendFailure = _offline;
      await show(tester);
      await write(tester, 'Hello');
      expect(find.text('Not sent. Tap to try again.'), findsOneWidget);
      expect(chats.attempts, hasLength(1));

      chats.sendFailure = null;
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send again'));
      await tester.pumpAndSettle();
      expect(find.text('Not sent. Tap to try again.'), findsNothing);
      expect(find.text('Hello'), findsOneWidget);
      expect(chats.attempts, hasLength(2));
      expect(chats.attempts.toSet(), hasLength(1));
    });

    testWidgets('can delete a message that was not sent', (tester) async {
      chats.sendFailure = _offline;
      await show(tester);
      await write(tester, 'Hello');
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsNothing);
      expect(chats.attempts, hasLength(1));
    });

    testWidgets('gives a refused text back', (tester) async {
      chats.sendFailure = const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_message',
      );
      await show(tester);
      await write(tester, 'Odd');
      expect(find.textContaining("This text can't be sent"), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Odd'), findsOneWidget);
      expect(find.text('Not sent. Tap to try again.'), findsNothing);
    });

    testWidgets('says when there were too many', (tester) async {
      chats.sendFailure = const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
      );
      await show(tester);
      await write(tester, 'Hello');
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Not sent. Tap to try again.'), findsOneWidget);
    });

    testWidgets('stops when the chat was closed meanwhile', (tester) async {
      await show(tester);
      chats
        ..chat = _chat(canSend: false)
        ..sendFailure = const AppException(
          AppFailure.validation,
          statusCode: 409,
          code: 'conversation_closed',
        );
      await write(tester, 'Hello');
      expect(find.textContaining('This chat is closed.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      // It cannot be sent any more, so it can only be deleted.
      expect(find.text('Not sent.'), findsOneWidget);
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(find.text('Send again'), findsNothing);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('counts near the longest text and stops after it', (
      tester,
    ) async {
      await show(tester);
      await tester.enterText(find.byType(TextField), 'a' * 1999);
      await tester.pump();
      expect(find.bySemanticsLabel('1 character left'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'a' * 2001);
      await tester.pump();
      await tester.tap(find.text('Send'), warnIfMissed: false);
      await tester.pump();
      expect(chats.attempts, isEmpty);
    });
  });

  group('the closing time', () {
    testWidgets('offers to connect', (tester) async {
      await show(tester);
      expect(
        find.text(
          'You can write until tomorrow, 11:00 AM. '
          'Connect to keep chatting after that.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(chats.log, contains('connect u-Kiran'));
      expect(find.text('Requested'), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
    });

    testWidgets('leads to the answer when the other one asked first', (
      tester,
    ) async {
      chats.answer = (state: ContactState.requestReceived, requestId: 'r9');
      await show(tester);
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(
        find.text('Kiran wants to connect. Then this chat stays open.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Answer'));
      await tester.pumpAndSettle();
      chats.chat = _chat(
        reasons: const [ChatReason.connection, ChatReason.nowInvitation],
      );
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(items.changes, ['accept r9']);
      expect(find.textContaining('until'), findsNothing);
      expect(find.text('Met through We Can Now'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('knows from the meeting who asked', (tester) async {
      meet((state: ContactState.requestReceived, requestId: 'r1'));
      await show(tester);
      expect(find.text('Answer'), findsOneWidget);
    });

    testWidgets('knows from the sent request who asked', (tester) async {
      now.sent = [
        NowInvitation(
          id: 'i1',
          direction: NowDirection.sent,
          person: nowPerson('Kiran'),
          contact: (state: ContactState.requestSent, requestId: 'r1'),
          details: nowDetails(endsAt: _now),
          sentAt: _now,
          isAccepted: true,
          conversationId: 'c1',
        ),
      ];
      await show(tester);
      expect(find.text('Requested'), findsOneWidget);
    });

    testWidgets('explains a refusal', (tester) async {
      chats.connectFailure = const AppException(
        AppFailure.validation,
        statusCode: 409,
        code: 'profile_hidden',
      );
      await show(tester);
      await tester.tap(find.text('Connect'));
      await tester.pumpAndSettle();
      expect(find.text('Connect'), findsOneWidget);
      await tester.tap(find.text('Show my profile'));
      await tester.pumpAndSettle();
      expect(events, ['profile']);
    });

    testWidgets('closes the page by itself', (tester) async {
      chats.chat = _chat(closesAt: _now.add(const Duration(seconds: 20)));
      await show(tester);
      expect(find.byType(TextField), findsOneWidget);
      clock = _now.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));
      expect(find.byType(TextField), findsNothing);
      expect(
        find.text('This chat is closed. Connect to write to each other again.'),
        findsOneWidget,
      );
    });

    testWidgets('is not shown when no end is set', (tester) async {
      chats.chat = _chat(reasons: const [ChatReason.connection]);
      await show(tester);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
      expect(find.textContaining('Meet in a public'), findsNothing);
    });
  });

  group('safety', () {
    testWidgets('reports the person', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Report or block Kiran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      expect(items.changes, ['report person u-Kiran: harassment']);
      expect(find.text('Report sent. Thank you.'), findsOneWidget);
    });

    testWidgets('reports one message by holding it, never an own one', (
      tester,
    ) async {
      chats
        ..add('Something bad')
        ..add('Please stop', isMine: true);
      await show(tester);
      await tester.longPress(find.text('Please stop'));
      await tester.pumpAndSettle();
      expect(find.text('Harassment'), findsNothing);
      await tester.longPress(find.text('Something bad'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      expect(items.changes, ['report message m1: harassment']);
    });

    testWidgets('blocks and closes', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Report or block Kiran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(items.changes, ['block u-Kiran']);
      expect(events, ['close']);
    });
  });

  group('a problem', () {
    testWidgets('offline offers to try again', (tester) async {
      chats
        ..add('Hello')
        ..loadFailure = _offline;
      await show(tester);
      expect(find.text('Hello'), findsNothing);
      chats.loadFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('not found says no more than that', (tester) async {
      chats.loadFailure = const AppException(
        AppFailure.notFound,
        statusCode: 404,
      );
      await show(tester);
      expect(find.text('Not available'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('a session that ended leads out', (tester) async {
      chats.loadFailure = const AppException(
        AppFailure.unauthorized,
        statusCode: 401,
      );
      await show(tester);
      expect(events, contains('ended'));
    });

    testWidgets('while catching up keeps what is there', (tester) async {
      chats.add('Hello');
      await show(tester);
      chats
        ..loadFailure = _offline
        ..signal();
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
    });
  });

  for (final look in looks) {
    for (final canSend in [true, false]) {
      testWidgets(
        '${canSend ? 'an open' : 'a closed'} chat fits ${look.name}',
        (tester) async {
          chats
            ..chat = _chat(
              canSend: canSend,
              closesAt: canSend ? _now.add(const Duration(hours: 25)) : null,
            )
            ..sendFailure = _offline
            ..add('A rather long message that needs more than one line here')
            ..add('Yes', isMine: true);
          await show(
            tester,
            isDark: look.isDark,
            scale: look.scale,
            size: look.size,
          );
          expect(find.text('Connect'), findsOneWidget);
          if (canSend) {
            await write(tester, 'Hello\n' * 8);
            if (look.scale > 1) {
              // The closing time stands under the newest message here.
              await tester.dragUntilVisible(
                find.text('Not sent. Tap to try again.'),
                find.byType(ListView),
                const Offset(0, 100),
              );
            }
            expect(find.text('Not sent. Tap to try again.'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        },
      );
    }
  }
}
