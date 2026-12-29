import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

import 'fake_chat_repository.dart';
import 'fake_discovery_repository.dart';
import 'fake_item_repository.dart';
import 'fake_now_repository.dart';
import 'fake_people_repository.dart';
import 'fake_plan_host.dart';
import 'now_samples.dart';
import 'page_harness.dart';
import 'plan_samples.dart';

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
  lastActivityAt: _now,
);

Conversation _group({bool canSend = true, DateTime? closesAt}) => Conversation(
  id: 'c1',
  isGroup: true,
  groupTitle: 'Board games night',
  activityId: 'a1',
  canSend: canSend,
  closesAt: closesAt ?? (canSend ? _now.add(const Duration(days: 9)) : null),
  lastActivityAt: _now,
);

const _offline = AppException(AppFailure.networkUnavailable);

void main() {
  late FakeChatRepository chats;
  late FakeNowRepository now;
  late FakeItemRepository items;
  late FakeConnectionRepository connections;
  late FakePlanHost planHost;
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
    items = FakeItemRepository(unusedDetails);
    connections = FakeConnectionRepository();
    planHost = FakePlanHost();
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
      onOpen: (destination) => events.add(switch (destination) {
        RefDestination(:final ref) => '${ref.type.name} ${ref.id}',
        PlanPartDestination(:final plan, :final part) =>
          '${part.name} of ${plan.id}',
        FinishProfileDestination() => 'profile',
        _ => '$destination',
      }),
      onBack: () => events.add('close'),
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
      connectionRepositoryProvider.overrideWithValue(connections),
      planHostProvider.overrideWithValue(planHost),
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
      expect(events, ['person u-Kiran']);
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
      expect(find.text('Message deleted'), findsOneWidget);
      expect(find.text('This chat is closed.'), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      expect(find.text('Leave chat'), findsOneWidget);
      expect(find.text('Report'), findsNothing);
      expect(find.text('Block'), findsNothing);
    });
  });

  group('a group', () {
    late FakePlanHost host;

    setUp(() {
      host = planHost;
      host.people[MemberStatus.accepted] = [
        for (final name in ['Riya', 'Suman', 'Nima'])
          PlanMember(
            person: PlanPerson(
              userId: 'u-$name',
              name: name,
              username: name == 'Suman' ? null : name.toLowerCase(),
            ),
            status: MemberStatus.accepted,
            since: _now,
          ),
        PlanMember(
          person: const PlanPerson(userId: 'me', name: 'Dana', isYou: true),
          status: MemberStatus.accepted,
          since: _now,
        ),
      ];
      items.answer = activityWith(role: PlanRole.accepted);
      chats.chat = _group();
    });

    /// Messages of [names], one each.
    void write(List<String> names) => chats.all = [
      for (final (index, name) in names.indexed)
        ChatMessage(
          id: 'm$index',
          sequence: index + 1,
          isMine: false,
          sentAt: _now,
          text: 'Message $index',
          senderId: 'u-$name',
          senderName: name,
        ),
    ];

    Future<void> choose(WidgetTester tester, String option) async {
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }

    testWidgets('names its activity, and who wrote what', (tester) async {
      write(['Riya', 'Riya', 'Suman']);
      await show(tester);
      expect(find.text('Board games night'), findsOneWidget);
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Suman'), findsOneWidget);
      // One face beside the last message of each.
      expect(find.byType(LetterFace), findsNWidgets(2));
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
      // The activity is still ahead, so the end is not worth a line.
      expect(find.textContaining('You can write until'), findsNothing);
    });

    for (final (words, details) in [
      ('Today, 4:00 PM', activityWith()),
      ('Was yesterday', activityWith(startsIn: const Duration(hours: -24))),
      ('Was on Thursday', activityWith(startsIn: const Duration(days: -3))),
      ('Was on 7 Dec', activityWith(startsIn: const Duration(days: -20))),
      ('Cancelled', activityWith(status: PlanStatus.cancelled)),
    ]) {
      testWidgets('says "$words"', (tester) async {
        items.answer = details;
        await show(tester);
        expect(find.text(words), findsOneWidget);
      });
    }

    testWidgets('begins with who else is in', (tester) async {
      await show(tester);
      expect(find.text('Say hello'), findsOneWidget);
      expect(find.text('Riya, Suman and Nima are in too.'), findsOneWidget);
      expect(find.byType(LetterFace), findsNWidgets(3));
    });

    testWidgets('leads to the plan and to who is going', (tester) async {
      await show(tester);
      await choose(tester, 'See the plan');
      await choose(tester, 'Who is going');
      expect(events, ['activity a1', 'going of a1']);
    });

    testWidgets('is left with the activity, after asking', (tester) async {
      await show(tester);
      await choose(tester, 'Leave activity');
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(items.changes, isEmpty);
      await choose(tester, 'Leave activity');
      await tester.tap(find.text('Leave activity').last);
      await tester.pumpAndSettle();
      expect(items.changes, ['leave a1']);
      expect(events, ['close']);
    });

    testWidgets('is not left by its host', (tester) async {
      items.answer = activityWith(role: PlanRole.host);
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      expect(find.text('Mute'), findsOneWidget);
      expect(find.text('Leave activity'), findsNothing);
      expect(find.text('Leave chat'), findsNothing);
      expect(find.text('Report activity'), findsNothing);
    });

    testWidgets('reports its activity', (tester) async {
      await show(tester);
      await choose(tester, 'Report activity');
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      expect(items.changes, ['report activity a1: harassment']);
    });

    testWidgets('works without its activity and its people', (tester) async {
      items.detailsFailure = _offline;
      host.listFailure = _offline;
      write(['Riya']);
      await show(tester);
      expect(find.text('Message 0'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      expect(find.text('See the plan'), findsOneWidget);
      expect(find.text('Leave activity'), findsNothing);
    });

    testWidgets('says until when after the activity', (tester) async {
      chats.chat = _group(closesAt: _now.add(const Duration(days: 6)));
      await show(tester);
      expect(
        find.text('You can write until 2 January, 10:00 AM.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('once closed can be read and left', (tester) async {
      chats.chat = _group(canSend: false);
      write(['Riya']);
      await show(tester);
      expect(find.text('This chat is closed.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Leave chat'));
      await tester.pumpAndSettle();
      expect(find.text('Leave this chat?'), findsOneWidget);
      await tester.tap(find.text('Leave chat').last);
      await tester.pumpAndSettle();
      expect(chats.log, contains('leave c1'));
      expect(events, ['close']);
    });

    testWidgets('has a menu for a message of somebody', (tester) async {
      write(['Riya', 'Suman']);
      await show(tester);
      await tester.longPress(find.text('Message 0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See profile'));
      await tester.pumpAndSettle();
      expect(events, ['person u-Riya']);

      await tester.longPress(find.text('Message 1'));
      await tester.pumpAndSettle();
      // Suman does not appear in People.
      expect(find.text('See profile'), findsNothing);
      await tester.tap(find.text('Report this message'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      expect(items.changes, ['report message m1: harassment']);
    });

    testWidgets('goes on without somebody who was blocked', (tester) async {
      write(['Riya', 'Suman']);
      await show(tester);
      await tester.longPress(find.text('Message 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block Suman'));
      await tester.pumpAndSettle();
      chats.all = [chats.all.first];
      await tester.tap(find.text('Block').last);
      await tester.pumpAndSettle();
      expect(items.changes, ['block u-Suman']);
      expect(events, isEmpty);
      expect(find.text('Message 0'), findsOneWidget);
      expect(find.text('Message 1'), findsNothing);
    });
  });

  group('typing', () {
    ChatTyping by(String name) =>
        ChatTyping(conversationId: 'c1', userId: 'u-$name', name: name);

    testWidgets('shows for five seconds after the last signal', (tester) async {
      chats.add('Hello');
      await show(tester);
      chats.tell(by('Kiran'));
      await tester.pump();
      expect(find.text('Kiran is typing'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      chats.tell(by('Kiran'));
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Kiran is typing'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Kiran is typing'), findsNothing);
    });

    testWidgets('ends when the message is there', (tester) async {
      await show(tester);
      chats.tell(by('Kiran'));
      await tester.pump();
      chats
        ..add('Here I am')
        ..signal();
      await tester.pumpAndSettle();
      expect(find.text('Here I am'), findsOneWidget);
      expect(find.text('Kiran is typing'), findsNothing);
    });

    testWidgets('names two and counts no more', (tester) async {
      chats
        ..chat = _group()
        ..add('Hello');
      await show(tester);
      chats
        ..tell(by('Asha'))
        ..tell(by('Suman'));
      await tester.pump();
      expect(find.text('Asha and Suman are typing'), findsOneWidget);
      chats.tell(by('Nima'));
      await tester.pump();
      expect(find.text('Several people are typing'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('of the person is told every three seconds', (tester) async {
      await show(tester);
      Future<void> type(String text) async {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump();
      }

      int told() => chats.log.where((one) => one == 'typing').length;
      await type(' ');
      expect(told(), 0);
      await type('H');
      await type('He');
      expect(told(), 1);
      clock = _now.add(const Duration(seconds: 3));
      await type('Hel');
      expect(told(), 2);
      await type('');
      expect(told(), 2);
    });
  });

  group('an own message', () {
    Future<void> delete(WidgetTester tester) async {
      await tester.longPress(find.text('Sunday?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message'));
      await tester.pumpAndSettle();
      expect(find.text('This cannot be undone.'), findsOneWidget);
      await tester.tap(find.text('Delete for everyone'));
      await tester.pumpAndSettle();
    }

    testWidgets('is deleted for everyone, after asking', (tester) async {
      chats.add('Sunday?', isMine: true);
      await show(tester);
      await delete(tester);
      expect(chats.log, contains('delete m1'));
      expect(find.text('Sunday?'), findsNothing);
      expect(find.text('Message deleted'), findsOneWidget);
      await tester.longPress(find.text('Message deleted'));
      await tester.pumpAndSettle();
      expect(find.text('Delete message'), findsNothing);
    });

    testWidgets('is deleted in a closed chat as well', (tester) async {
      chats
        ..chat = _chat(canSend: false)
        ..add('Sunday?', isMine: true);
      await show(tester);
      await delete(tester);
      expect(chats.log, contains('delete m1'));
    });

    testWidgets('stays when deleting fails', (tester) async {
      chats
        ..add('Sunday?', isMine: true)
        ..changeFailure = _offline;
      await show(tester);
      await delete(tester);
      expect(find.text('Sunday?'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  testWidgets('a message deleted by somebody else empties at once', (
    tester,
  ) async {
    chats.add('Oops');
    await show(tester);
    chats.tell(const ChatMessageDeleted('m1'));
    await tester.pumpAndSettle();
    expect(find.text('Oops'), findsNothing);
    expect(find.text('Message deleted'), findsOneWidget);
  });

  testWidgets('after lost signals the page is read again from its start', (
    tester,
  ) async {
    chats
      ..add('One')
      ..add('Two');
    await show(tester);
    chats
      ..all = [chats.all.first.emptied(), chats.all.last]
      ..add('Three')
      ..tell(const ChatSignalsMissed());
    await tester.pumpAndSettle();
    expect(chats.log, contains('after 0'));
    expect(find.text('One'), findsNothing);
    expect(find.text('Message deleted'), findsOneWidget);
    expect(find.text('Three'), findsOneWidget);
  });

  testWidgets('a chat the person is no longer in goes away', (tester) async {
    chats.add('One');
    await show(tester);
    chats
      ..loadFailure = const AppException(AppFailure.notFound, statusCode: 404)
      ..signal();
    await tester.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    expect(find.text('Not available'), findsOneWidget);
  });

  group('the menu', () {
    testWidgets('mutes, and says so', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mute'));
      await tester.pumpAndSettle();
      expect(chats.log, contains('mute c1'));
      expect(find.textContaining('Your phone stays silent'), findsOneWidget);
    });

    testWidgets('leaves a chat of two, after asking', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave chat'));
      await tester.pumpAndSettle();
      expect(find.text('Leave the chat with Kiran?'), findsOneWidget);
      await tester.tap(find.text('Leave chat').last);
      await tester.pumpAndSettle();
      expect(chats.log, contains('leave c1'));
      expect(events, ['close']);
    });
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
      expect(chats.log, ['typing', 'send See you']);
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
      expect(connections.log, ['accept r9']);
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
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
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
      expect(find.text('Your message'), findsOneWidget);
      expect(find.text('Report this message'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Something bad'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment'));
      await tester.pumpAndSettle();
      expect(items.changes, ['report message m1: harassment']);
    });

    testWidgets('blocks and closes', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Options for this chat'));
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
    testWidgets('a group fits ${look.name}', (tester) async {
      items.answer = activityWith(role: PlanRole.accepted);
      planHost.people[MemberStatus.accepted] = [
        for (final name in ['Asha', 'Suman', 'Nima'])
          memberOf(personOf(name), MemberStatus.accepted),
      ];
      chats.chat = _group();
      Future<void> expectFits() async {
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }

      await show(
        tester,
        isDark: look.isDark,
        scale: look.scale,
        size: look.size,
      );
      await expectFits();
      chats
        ..chat = _group(canSend: false)
        ..all = [
          for (final (index, name) in ['Asha', 'Asha', 'Suman'].indexed)
            ChatMessage(
              id: 'm$index',
              sequence: index + 1,
              isMine: false,
              sentAt: _now,
              text: index == 1 ? null : 'A message with more than one line',
              senderId: name.toLowerCase(),
              senderName: name,
            ),
        ]
        ..signal();
      await tester.pumpAndSettle();
      await expectFits();
      expect(find.text('Leave chat'), findsOneWidget);
    });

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
