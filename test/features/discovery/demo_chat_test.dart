import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/data/demo_chat.dart';
import 'package:we_can/features/discovery/data/demo_chat_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_now_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/chat_message.dart';
import 'package:we_can/features/discovery/domain/chat_signal.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';

/// The sample chats follow the backend's rules, so that trying the demo
/// shows what the real app does.
void main() {
  late DateTime clock;
  late DemoDiscoveryRepository discovery;
  late DemoNowRepository now;
  late DemoChatRepository chats;

  setUp(() {
    clock = DateTime.utc(2026, 12, 27, 4, 15);
    discovery = DemoDiscoveryRepository(
      clock: () => clock,
      delay: Duration.zero,
    );
    now = DemoNowRepository(discovery);
    chats = DemoChatRepository(discovery);
  });

  Future<void> meetNima() async {
    await now.start(const NowChoices());
    await now.accept('nima');
  }

  Matcher refusedWith(String code) =>
      throwsA(isA<AppException>().having((one) => one.code, 'code', code));

  test('a chat opens with a yes and closes a day after the meeting', () async {
    await expectLater(chats.conversation('nima'), refusedWith('not_found'));
    await meetNima();
    final endsAt = (await now.own()).session!.endsAt;
    var chat = await chats.conversation('nima');
    expect(chat.closesAt, endsAt.add(const Duration(hours: 24)));
    expect(chat.isOpenAt(clock), isTrue);

    clock = chat.closesAt!;
    expect(chat.isOpenAt(clock), isFalse);
    chat = await chats.conversation('nima');
    expect(chat.canSend, isFalse);
    expect((await chats.messages('nima')).messages, isNotEmpty);
    await expectLater(
      chats.send('nima', clientMessageId: 'a', text: 'Late'),
      refusedWith('conversation_closed'),
    );
  });

  test('ending early counts the day from then', () async {
    await meetNima();
    await now.end('own');
    expect(
      (await chats.conversation('nima')).closesAt,
      clock.add(const Duration(hours: 24)),
    );
  });

  test('a repeated message is stored once', () async {
    await meetNima();
    final first = await chats.send('nima', clientMessageId: 'a', text: 'Hi');
    final again = await chats.send('nima', clientMessageId: 'a', text: 'Hi');
    expect(again.id, first.id);
    expect((await chats.messages('nima')).messages, hasLength(2));
  });

  test('connecting is asked once, and finds who asked first', () async {
    final asked = await chats.connect('asha');
    expect(asked.state, ContactState.requestSent);
    expect(await chats.connect('asha'), asked);
    expect((await chats.connect('kiran')).state, ContactState.requestReceived);
  });

  test('reading the earlier chat takes its notification back', () async {
    final unread = discovery.participation.unread;
    expect(unread, contains(DemoParticipation.messageNotification));
    final chat = await chats.conversation(DemoChat.earlierFriend);
    expect((chat.unread, chat.canSend), (1, false));
    final page = await chats.messages(DemoChat.earlierFriend);
    await chats.markRead(
      DemoChat.earlierFriend,
      sequence: page.messages.last.sequence,
    );
    expect(unread, isNot(contains(DemoParticipation.messageNotification)));
  });

  group('all chats', () {
    Future<List<String>> ids() async => [
      for (final chat in (await chats.conversations()).items) chat.id,
    ];

    test('come the last active first, with every case', () async {
      final all = (await chats.conversations()).items;
      final times = [for (final chat in all) chat.lastActivityAt];
      expect(times, [...times]..sort((a, b) => b.compareTo(a)));
      expect(all.where((chat) => chat.isGroup), isNotEmpty);
      expect(all.where((chat) => chat.unread > 0), isNotEmpty);
      expect(all.where((chat) => chat.isMuted), isNotEmpty);
      expect(all.where((chat) => !chat.isOpenAt(clock)), isNotEmpty);
    });

    test('are none for somebody new', () async {
      chats = DemoChatRepository(
        DemoDiscoveryRepository(
          clock: () => clock,
          delay: Duration.zero,
          isNewcomer: true,
        ),
      );
      expect(await ids(), isEmpty);
    });

    test('lose one that the person left', () async {
      expect(await ids(), contains('riya'));
      await chats.leave('riya');
      expect(await ids(), isNot(contains('riya')));
      await expectLater(chats.conversation('riya'), refusedWith('not_found'));
    });

    test('keep the open one of an activity until it is left', () async {
      final group = (await chats.conversations()).items.firstWhere(
        (chat) => chat.isGroup && chat.canSend,
      );
      await expectLater(
        chats.leave(group.id),
        refusedWith('leave_activity_first'),
      );
    });
  });

  test('deleting an own message empties it and tells the app', () async {
    final sent = await chats.send('sunita', clientMessageId: 'a', text: 'Hi');
    final signals = <ChatSignal>[];
    final listening = chats.signals.listen(signals.add);
    await chats.deleteMessage('sunita', messageId: sent.id);
    await Future<void>.delayed(Duration.zero);
    await listening.cancel();
    expect((await chats.conversation('sunita')).lastMessage!.isDeleted, isTrue);
    expect(signals.whereType<ChatMessageDeleted>(), hasLength(1));
    expect(signals.last, isA<ChatChanged>());
    // Never a message of somebody else.
    final theirs = (await chats.messages('sunita')).messages.first;
    await expectLater(
      chats.deleteMessage('sunita', messageId: theirs.id),
      refusedWith('not_found'),
    );
  });

  test('messages stay in order and never double', () {
    ChatMessage message(int sequence) => ChatMessage(
      id: '$sequence',
      sequence: sequence,
      isMine: false,
      sentAt: clock,
    );
    expect(
      mergeMessages(
        [message(3), message(4)],
        [message(4), message(1), message(2)],
      ).map((one) => one.sequence),
      [1, 2, 3, 4],
    );
  });

  test('a deleted message stays so, whatever arrives late', () {
    ChatMessage message(String? text) => ChatMessage(
      id: '1',
      sequence: 1,
      isMine: true,
      sentAt: clock,
      text: text,
    );
    expect(
      mergeMessages([message(null)], [message('Hi')]).single.isDeleted,
      isTrue,
    );
    expect(
      mergeMessages([message('Hi')], [message(null)]).single.isDeleted,
      isTrue,
    );
  });
}
