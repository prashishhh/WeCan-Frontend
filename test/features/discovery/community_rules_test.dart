import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_community_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';

import 'page_harness.dart';

Matcher _refused(String code) =>
    throwsA(isA<AppException>().having((error) => error.code, 'code', code));

void main() {
  late DateTime now;
  late DemoDiscoveryRepository discovery;
  late DemoCommunityRepository communities;
  late DemoListRepository lists;

  const form = CommunityForm(
    name: 'River swimmers',
    description: 'We swim when it is warm.',
    rules: 'Never alone.',
    category: 'sports',
    area: DemoDiscoveryRepository.homeArea,
  );

  setUp(() {
    now = harnessNow;
    discovery = DemoDiscoveryRepository(clock: () => now, delay: Duration.zero);
    communities = DemoCommunityRepository(discovery);
    lists = DemoListRepository(discovery);
  });

  Future<OwnEntry> own(String id) async =>
      (await lists.own(ItemType.community))
          .firstWhere((entry) => entry.ref.id == id);

  group('the answers', () {
    test('need a name, words, rules, a kind and a city', () {
      expect(form.isComplete, isTrue);
      expect(form.copyWith(name: ' ').isComplete, isFalse);
      expect(form.copyWith(description: '').isComplete, isFalse);
      expect(form.copyWith(rules: '').isComplete, isFalse);
      expect(const CommunityForm(name: 'a', category: 'b').hasPlace, isFalse);
      expect(const CommunityForm().isEmpty, isTrue);
    });

    test('name no area for a community that is everywhere', () {
      final everywhere = form.copyWith(scope: CommunityScope.global);
      expect(everywhere.sentArea, isNull);
      expect(everywhere.isComplete, isTrue);
    });
  });

  group('making one', () {
    test('goes from a draft to the team', () async {
      final id = await communities.create(form);
      expect((await own(id)).standing, OwnStanding.draft);
      expect(await communities.publish(id), CommunityStatus.waitingForCheck);
      expect((await own(id)).standing, OwnStanding.checked);
    });

    test('works once in a day', () async {
      await communities.create(form);
      await expectLater(
        communities.create(form),
        throwsA(
          isA<AppException>().having(
            (error) => error.failure,
            'failure',
            AppFailure.rateLimited,
          ),
        ),
      );
      now = now.add(const Duration(days: 1));
      await communities.create(form);
    });

    test('names the answer with a phone number in it', () async {
      await expectLater(
        communities.create(form.copyWith(rules: 'Call 9841234567')),
        throwsA(
          isA<AppException>()
              .having((e) => e.code, 'code', 'contact_details_not_allowed')
              .having((e) => e.field, 'field', 'rules'),
        ),
      );
    });

    test('a deleted draft is gone', () async {
      final id = await communities.create(form);
      await communities.close(id);
      expect(
        (await lists.own(ItemType.community)).map((entry) => entry.ref.id),
        isNot(contains(id)),
      );
    });
  });

  test('new words wait for the team, joining changes at once', () async {
    final readers = discovery.communities['readers']!.form;
    expect(
      await communities.update(
        'readers',
        readers.copyWith(joining: JoiningRule.open),
      ),
      isFalse,
    );
    expect(
      await communities.update('readers', readers.copyWith(name: 'Readers')),
      isTrue,
    );
    expect(discovery.communities['readers']!.form.name, 'Sunday Readers');
  });

  group('people', () {
    Future<List<String>> names(CommunityPeopleList list) async => [
      for (final member in (await communities.members('readers', list)).items)
        member.person.name,
    ];

    test('who asked is in after a yes', () async {
      expect(await names(CommunityPeopleList.pending), contains('Nima'));
      await communities.accept('readers', 'nima');
      expect(await names(CommunityPeopleList.pending), isNot(contains('Nima')));
      expect(await names(CommunityPeopleList.accepted), contains('Nima'));
    });

    test('a ban ends in its own list', () async {
      await communities.remove('readers', 'suman', ban: true);
      expect(await names(CommunityPeopleList.banned), contains('Suman'));
    });

    test('only who manages it sees who asked', () async {
      await expectLater(
        communities.members('cyclists', CommunityPeopleList.pending),
        throwsA(isA<AppException>()),
      );
    });

    test('an owner hands over before they leave', () async {
      await expectLater(
        communities.leave('readers'),
        _refused('owner_must_transfer'),
      );
      await communities.handOver('readers', 'riya');
      await communities.leave('readers');
    });

    test('a member can do what their role allows, and no more', () {
      expect(CommunityRole.admin.canRemove(CommunityRole.member), isTrue);
      expect(CommunityRole.admin.canRemove(CommunityRole.owner), isFalse);
      expect(CommunityRole.member.canRemove(CommunityRole.member), isFalse);
    });
  });

  group('posts', () {
    test('that are sent twice are there once', () async {
      for (var i = 0; i < 2; i++) {
        await communities.writePost(
          'cyclists',
          clientPostId: 'one',
          text: 'Hello',
        );
      }
      final posts = (await communities.posts('cyclists')).items;
      expect(posts.where((post) => post.id == 'one'), hasLength(1));
    });

    test('are read by members alone where the community says so', () async {
      await expectLater(
        communities.posts('film-circle'),
        throwsA(isA<AppException>()),
      );
    });

    test('that are deleted take no reply', () async {
      await communities.deletePost('hello');
      await expectLater(
        communities.writeReply('hello', clientReplyId: 'r', text: 'Hi'),
        _refused('post_deleted'),
      );
    });
  });
}
