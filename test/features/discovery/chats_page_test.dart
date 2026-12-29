import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_entries.dart';
import 'package:we_can/features/discovery/presentation/chats/chats_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/widgets/portrait_tile.dart';

import 'fake_chat_repository.dart';
import 'fake_discovery_repository.dart';
import 'fake_item_repository.dart';
import 'fake_now_repository.dart';
import 'fake_people_repository.dart';
import 'now_samples.dart';
import 'page_harness.dart';
import 'plan_samples.dart';

/// 10:00 on Sunday 27 December in Nepal.
final _now = harnessNow;

ChatMessage _message(
  String? text, {
  String by = 'Kiran',
  bool isMine = false,
  int sequence = 1,
}) => ChatMessage(
  id: 'm$sequence',
  sequence: sequence,
  isMine: isMine,
  sentAt: _now,
  text: text,
  senderId: isMine ? 'me' : 'u-$by',
  senderName: by,
);

/// The chat with [name], or of an activity with that title.
Conversation _chat(
  String name, {
  Duration ago = Duration.zero,
  ChatMessage? last,
  int unread = 0,
  bool isGroup = false,
  bool canSend = true,
  bool isMuted = false,
  DateTime? closesAt,
}) => Conversation(
  id: name,
  isGroup: isGroup,
  person: isGroup ? null : nowPerson(name),
  groupTitle: isGroup ? name : null,
  activityId: isGroup ? 'a1' : null,
  reasons: isGroup ? const [] : const [ChatReason.connection],
  canSend: canSend,
  closesAt: closesAt,
  unread: unread,
  isMuted: isMuted,
  lastMessage: last,
  lastActivityAt: _now.subtract(ago),
);

const _offline = AppException(AppFailure.networkUnavailable);

void main() {
  late FakeChatRepository chats;
  late FakeItemRepository items;
  late List<String> events;

  setUpAll(loadFonts);

  setUp(() {
    events = [];
    chats = FakeChatRepository(_chat('Kiran'), now: _now)
      ..list = [
        _chat('Riya', last: _message('That bakery!', by: 'Riya'), unread: 1),
        _chat(
          'Evening badminton',
          isGroup: true,
          ago: const Duration(minutes: 20),
          last: _message('Two rackets', by: 'Asha'),
          unread: 2,
        ),
        _chat(
          'Suman',
          ago: const Duration(hours: 1),
          last: _message('Thanks', isMine: true),
          isMuted: true,
        ),
        _chat('Kiran', ago: const Duration(days: 1), last: _message(null)),
        _chat('Nima', ago: const Duration(days: 3)),
        _chat(
          'Bikash',
          ago: const Duration(days: 15),
          last: _message('Bye', by: 'Bikash'),
          canSend: false,
        ),
      ];
    items = FakeItemRepository(activityWith(role: PlanRole.accepted));
  });

  Future<void> show(
    WidgetTester tester, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 1200),
  }) => showPage(
    tester,
    Scaffold(
      body: ChatsPage(
        onOpen: (destination) => events.add(switch (destination) {
          ChatDestination(:final conversationId) => 'chat $conversationId',
          RefDestination(:final ref) => '${ref.type.name} ${ref.id}',
          SectionDestination(:final section) => section.name,
          _ => '$destination',
        }),
        onSessionEnded: () => events.add('ended'),
      ),
    ),
    isDark: isDark,
    scale: scale,
    size: size,
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: nowArea)),
      ),
      chatRepositoryProvider.overrideWithValue(chats),
      nowRepositoryProvider.overrideWithValue(
        FakeNowRepository(const OwnNow(area: nowArea)),
      ),
      itemRepositoryProvider.overrideWithValue(items),
      safetyRepositoryProvider.overrideWithValue(items),
      connectionRepositoryProvider.overrideWithValue(
        FakeConnectionRepository(),
      ),
    ],
  );

  /// Presses and holds [name], and takes [option] from the menu.
  Future<void> choose(WidgetTester tester, String name, String option) async {
    await tester.longPress(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  /// Replaces one chat on the server and says so.
  void change(String id, Conversation chat) => chats
    ..list = [
      for (final one in chats.list!)
        if (one.id != id) one,
      chat,
    ]
    ..signal(id);

  group('the list', () {
    testWidgets('leads with what is new, then the rest', (tester) async {
      await show(tester);
      expect(find.text('New for you'), findsOneWidget);
      expect(find.byType(PortraitTile), findsNWidgets(2));
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.byType(ChatRow), findsNWidgets(4));

      expect(find.text('That bakery!'), findsOneWidget);
      expect(find.text('Asha: Two rackets'), findsOneWidget);
      expect(find.text('You: Thanks'), findsOneWidget);
      expect(find.text('Message deleted'), findsOneWidget);
      expect(find.text('Say hello'), findsOneWidget);
      expect(find.text('This chat is closed'), findsOneWidget);
      for (final when in ['9:00 AM', 'Yesterday', 'Thursday', '12 Dec']) {
        expect(find.text(when), findsOneWidget);
      }
      expect(
        find.bySemanticsLabel('Suman, You: Thanks, 9:00 AM, Muted'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Riya, New, That bakery!, 10:00 AM'),
        findsOneWidget,
      );
    });

    testWidgets('has no headings when nothing is new', (tester) async {
      chats.list = [_chat('Nima')];
      await show(tester);
      expect(find.text('New for you'), findsNothing);
      expect(find.text('Earlier'), findsNothing);
      expect(find.text('Nima'), findsOneWidget);
    });

    testWidgets('has no empty rest when everything is new', (tester) async {
      chats.list = [_chat('Riya', last: _message('Hi'), unread: 1)];
      await show(tester);
      expect(find.text('Earlier'), findsNothing);
      expect(find.text('No chats yet'), findsNothing);
    });

    testWidgets('says until when a chat is open', (tester) async {
      chats.list = [
        _chat(
          'Nima',
          last: _message('Bye'),
          closesAt: _now.add(const Duration(hours: 8)),
        ),
      ];
      await show(tester);
      expect(find.text('Open until today, 6:00 PM'), findsOneWidget);
    });

    testWidgets('opens a chat', (tester) async {
      await show(tester);
      await tester.tap(find.text('Riya'));
      await tester.tap(find.text('Nima'));
      expect(events, ['chat Riya', 'chat Nima']);
    });

    testWidgets('loads the next page', (tester) async {
      chats.nextCursor = 'next';
      await show(tester);
      expect(chats.log, ['list first', 'list next']);
    });

    testWidgets('leads on when it is empty', (tester) async {
      chats.list = [];
      await show(tester);
      expect(find.text('No chats yet'), findsOneWidget);
      await tester.tap(find.text('Look at people'));
      await tester.tap(find.text('See activities'));
      expect(events, ['people', 'activities']);
    });

    testWidgets('offline offers to try again', (tester) async {
      chats.loadFailure = _offline;
      await show(tester);
      expect(find.text('You are offline'), findsOneWidget);
      chats.loadFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Nima'), findsOneWidget);
    });

    testWidgets('leads out when the session ended', (tester) async {
      chats.loadFailure = const AppException(
        AppFailure.unauthorized,
        statusCode: 401,
      );
      await show(tester);
      expect(events, contains('ended'));
    });
  });

  group('live', () {
    testWidgets('a new message brings its chat to the front', (tester) async {
      await show(tester);
      change('Nima', _chat('Nima', last: _message('Hi there'), unread: 1));
      await tester.pumpAndSettle();
      expect(find.byType(PortraitTile), findsNWidgets(3));
      expect(find.text('Hi there'), findsOneWidget);
      // Only that chat was read, not the list.
      expect(chats.log, ['list first']);
    });

    testWidgets('a chat that is gone leaves the list', (tester) async {
      await show(tester);
      chats
        ..list = [
          for (final one in chats.list!)
            if (one.id != 'Nima') one,
        ]
        ..signal('Nima');
      await tester.pumpAndSettle();
      expect(find.text('Nima'), findsNothing);
      expect(find.text('Kiran'), findsOneWidget);
    });

    testWidgets('lost signals read the list again', (tester) async {
      await show(tester);
      chats
        ..list = [_chat('Asha')]
        ..tell(const ChatSignalsMissed());
      await tester.pumpAndSettle();
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Nima'), findsNothing);
    });

    testWidgets('a failure keeps what is there', (tester) async {
      await show(tester);
      chats
        ..loadFailure = _offline
        ..signal('Nima')
        ..tell(const ChatSignalsMissed());
      await tester.pumpAndSettle();
      expect(find.text('Nima'), findsOneWidget);
    });

    testWidgets('says who is typing until their message comes', (tester) async {
      await show(tester);
      chats.tell(
        const ChatTyping(
          conversationId: 'Nima',
          userId: 'u-Nima',
          name: 'Nima',
        ),
      );
      await tester.pump();
      expect(find.text('Nima is typing'), findsOneWidget);
      expect(find.text('Say hello'), findsNothing);
      change(
        'Nima',
        _chat('Nima', last: _message('Hi', by: 'Nima'), unread: 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nima is typing'), findsNothing);
      expect(find.text('Hi'), findsOneWidget);
    });
  });

  group('holding a chat', () {
    testWidgets('opens the profile', (tester) async {
      await show(tester);
      await choose(tester, 'Nima', 'See profile');
      expect(events, ['person u-Nima']);
    });

    testWidgets('mutes and unmutes', (tester) async {
      await show(tester);
      await choose(tester, 'Nima', 'Mute');
      expect(chats.log, contains('mute Nima'));
      await choose(tester, 'Suman', 'Unmute');
      expect(chats.log, contains('unmute Suman'));
    });

    testWidgets('leaves a chat of two', (tester) async {
      await show(tester);
      await choose(tester, 'Nima', 'Leave chat');
      await tester.tap(find.text('Leave chat').last);
      await tester.pumpAndSettle();
      expect(chats.log, contains('leave Nima'));
      expect(find.text('Nima'), findsNothing);
    });

    testWidgets('leaves an activity', (tester) async {
      await show(tester);
      await choose(tester, 'Evening badminton', 'Leave activity');
      await tester.tap(find.text('Leave activity').last);
      await tester.pumpAndSettle();
      expect(items.changes, ['leave a1']);
      expect(find.text('Evening badminton'), findsNothing);
    });

    testWidgets('keeps the chat when leaving fails', (tester) async {
      chats.changeFailure = _offline;
      await show(tester);
      await choose(tester, 'Nima', 'Leave chat');
      await tester.tap(find.text('Leave chat').last);
      await tester.pumpAndSettle();
      expect(find.text('Nima'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('blocks, and reads the list again', (tester) async {
      await show(tester);
      await choose(tester, 'Nima', 'Block');
      await tester.tap(find.text('Block').last);
      await tester.pumpAndSettle();
      expect(items.changes, ['block u-Nima']);
      expect(chats.log.where((one) => one == 'list first'), hasLength(2));
    });
  });

  for (final look in looks) {
    testWidgets('fits ${look.name}', (tester) async {
      chats.list = [
        ...chats.list!,
        _chat(
          'Anupama Shrestha Gurung',
          last: _message('A long message that has to end somewhere on the row'),
          isMuted: true,
        ),
        _chat(
          'Sunrise walk to the river with everybody',
          isGroup: true,
          last: _message('See you', by: 'Asha'),
          unread: 1,
          isMuted: true,
          closesAt: _now.add(const Duration(days: 3)),
        ),
      ];
      await show(
        tester,
        isDark: look.isDark,
        scale: look.scale,
        size: look.size,
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.scrollUntilVisible(
        find.text('Bikash'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
