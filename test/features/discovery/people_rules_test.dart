import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations_en.dart';
import 'package:we_can/features/discovery/data/demo_connection_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_people_repository.dart';
import 'package:we_can/features/discovery/data/preferences_people_view_store.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/presentation/people/people_text.dart';

import 'page_harness.dart';
import 'people_samples.dart';

void main() {
  final strings = AppLocalizationsEn();

  group('The words about somebody', () {
    test('lead with what both like, three at most', () {
      final person = samplePerson(
        'Kiran',
        shared: ['Trekking', 'Cycling', 'Cooking', 'Chess'],
      );
      expect(person.headline(strings), 'Trekking, cycling and cooking');
      expect(person.bigWords(strings).lines, [
        'Trekking, cycling',
        'and cooking',
      ]);
      expect(person.sharedInText(strings), 'trekking, cycling and cooking');
    });

    test('say what they look for when nothing is shared', () {
      final person = samplePerson(
        'Kiran',
        shared: [],
        intents: [NowIntent.friendship, NowIntent.activities],
      );
      expect(person.headline(strings), startsWith('Looking for '));
      expect(person.wantsBelow(strings), startsWith('Also looking for '));
      expect(
        samplePerson('Kiran', shared: [], intents: []).headline(strings),
        'Kiran',
      );
    });

    test('leave out an age that is not shown, and never tell a distance', () {
      final hidden = samplePerson('Kiran', age: null);
      expect(hidden.nameAndAge(strings), 'Kiran');
      expect(hidden.ageAndPlace(strings), 'In your city');
      final elsewhere = samplePerson('Kiran', sameArea: false);
      expect(elsewhere.place(strings), 'Bharatpur');
      expect(elsewhere.ageAndPlace(strings), isNot(contains('km')));
    });
  });

  test('a filter counts its parts, not their words', () {
    const filter = PeopleFilter(
      intents: {NowIntent.friendship, NowIntent.activities},
      area: peopleArea,
    );
    expect(filter.count, 2);
    expect(filter.copyWith(area: () => null).count, 1);
    expect(const PeopleFilter().isEmpty, isTrue);
  });

  test('only the way of looking is kept on the phone', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final preferences = SharedPreferencesAsync();
    final store = PreferencesPeopleViewStore(preferences);
    expect(await store.read(), PeopleView.list);
    await store.write(PeopleView.cards);
    expect(await store.read(), PeopleView.cards);
    final all = await preferences.getAll();
    expect(all.values, ['cards']);
    await preferences.setString(all.keys.single, 'something else');
    expect(await store.read(), PeopleView.list);
  });

  group('The demo', () {
    late DemoDiscoveryRepository discovery;
    late DemoPeopleRepository people;
    late DemoConnectionRepository connections;

    setUp(() {
      discovery = DemoDiscoveryRepository(
        clock: () => harnessNow,
        delay: Duration.zero,
      );
      people = DemoPeopleRepository(discovery);
      connections = DemoConnectionRepository(discovery);
    });

    Matcher refusedWith(String code) =>
        throwsA(isA<AppException>().having((one) => one.code, 'code', code));

    Future<List<String>> cards() async => [
      for (final person in await people.cards(const PeopleFilter())) person.id,
    ];

    test('has no card of anybody who waits or is connected', () async {
      expect(await cards(), isNot(contains('kiran')));
      expect(await cards(), isNot(contains('riya')));
      expect(await cards(), contains('asha'));
    });

    test('keeps a choice until it is undone', () async {
      expect(await people.choose('priya', PersonChoice.notNow), isNull);
      expect(await cards(), isNot(contains('priya')));
      await people.undoChoice('priya');
      expect(await cards(), contains('priya'));
    });

    test('connects two who both want it', () async {
      final connection = await people.choose('asha', PersonChoice.connect);
      expect(connection?.conversationId, isNotNull);
      expect(
        (await people.person('asha')).person.contact,
        ContactState.connected,
      );
      await expectLater(
        people.choose('asha', PersonChoice.connect),
        refusedWith('already_connected'),
      );
    });

    test('shows a request to whoever received it, until the answer', () async {
      final waiting = await people.person('kiran');
      expect(waiting.request?.introduction, isNotNull);
      expect(waiting.person.contactId, isNotNull);
      await connections.accept(waiting.person.contactId!);
      expect((await people.person('kiran')).request, isNull);
      await expectLater(
        connections.accept(waiting.person.contactId!),
        refusedWith('request_closed'),
      );
    });

    test('refuses contact details in a note', () async {
      for (final note in [
        'Call 9812345678',
        'me@example.com',
        'https://example.com',
      ]) {
        await expectLater(
          connections.send('asha', introduction: note),
          refusedWith('contact_details_not_allowed'),
          reason: note,
        );
      }
      await connections.send('asha', introduction: ' Hello ');
      final sent = await connections.requests(RequestDirection.sent);
      expect(sent.items.single.introduction, 'Hello');
      await expectLater(
        connections.send('asha'),
        refusedWith('request_already_waiting'),
      );
    });

    test('a request that was taken back can be sent again', () async {
      final id = await connections.send('asha');
      await connections.cancel(id);
      expect((await people.person('asha')).person.contact, ContactState.none);
      await connections.send('asha');
    });

    test('gives one answer for whoever is blocked or unknown', () async {
      discovery.participation.blocked.add('asha');
      for (final id in ['asha', 'nobody']) {
        await expectLater(people.person(id), refusedWith('not_found'));
        await expectLater(people.byUsername(id), refusedWith('not_found'));
      }
    });

    test('finds only people who show their age by age', () async {
      const filter = PeopleFilter(ages: allAges);
      final found = (await people.people(filter)).items;
      expect(found, isNotEmpty);
      expect(found.every((person) => person.age != null), isTrue);
    });
  });
}
