import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/features/discovery/data/demo_community_repository.dart';
import 'package:we_can/features/discovery/data/demo_connection_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_people_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan_host.dart';
import 'package:we_can/features/discovery/data/demo_profile_repository.dart';
import 'package:we_can/features/discovery/data/demo_saved_repository.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_maker.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/community_posts.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/presentation/communities/communities_page.dart';
import 'package:we_can/features/discovery/presentation/community/about_page.dart';
import 'package:we_can/features/discovery/presentation/community/community_page.dart';
import 'package:we_can/features/discovery/presentation/community_people/community_invite_page.dart';
import 'package:we_can/features/discovery/presentation/community_people/community_people_page.dart';
import 'package:we_can/features/discovery/presentation/community_plans/community_plans_page.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_page.dart';
import 'package:we_can/features/discovery/presentation/community_posts/write_post_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_answer_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_cover_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/edit_community_page.dart';
import 'package:we_can/features/discovery/presentation/make_community/make_community_page.dart';

import 'page_harness.dart';

const _offline = AppException(AppFailure.networkUnavailable);

/// The sample communities, with a connection that can fail.
final class _Communities implements CommunityPosts, CommunityMaker {
  _Communities(this.demo);

  final DemoCommunityRepository demo;

  /// Fails the next call before it reaches the backend.
  AppException? failure;

  /// Loses the answer of the next draft, which is saved all the same.
  bool losesDraft = false;
  final calls = <String>[];

  Future<T> _send<T>(String call, Future<T> Function() send) {
    calls.add(call);
    final failure = this.failure;
    this.failure = null;
    return failure == null ? send() : Future.error(failure);
  }

  @override
  Future<String> create(CommunityForm form) => _send('create', () async {
    final id = await demo.create(form);
    if (!losesDraft) return id;
    losesDraft = false;
    throw const AppException(AppFailure.timeout);
  });

  @override
  Future<bool> update(String id, CommunityForm form) =>
      _send('update', () => demo.update(id, form));

  @override
  Future<CommunityStatus> publish(String id) =>
      _send('publish', () => demo.publish(id));

  @override
  Future<void> close(String id) => _send('close', () => demo.close(id));

  @override
  Future<void> setCover(String id, {required String path}) =>
      _send('cover $path', () => demo.setCover(id, path: path));

  @override
  Future<void> removeCover(String id) =>
      _send('remove cover', () => demo.removeCover(id));

  @override
  Future<ListPage<CommunityPost>> posts(String id, {String? cursor}) =>
      demo.posts(id, cursor: cursor);

  @override
  Future<CommunityPost> post(String id) => demo.post(id);

  @override
  Future<ListPage<CommunityReply>> replies(String id, {String? cursor}) =>
      demo.replies(id, cursor: cursor);

  @override
  Future<String> writePost(
    String id, {
    required String clientPostId,
    required String text,
  }) => _send(
    'post $clientPostId',
    () => demo.writePost(id, clientPostId: clientPostId, text: text),
  );

  @override
  Future<String> writeReply(
    String id, {
    required String clientReplyId,
    required String text,
  }) => _send(
    'reply $clientReplyId',
    () => demo.writeReply(id, clientReplyId: clientReplyId, text: text),
  );

  @override
  Future<void> deletePost(String id) =>
      _send('delete $id', () => demo.deletePost(id));

  @override
  Future<void> deleteReply(String id) =>
      _send('delete $id', () => demo.deleteReply(id));

  @override
  Future<void> markRead(String id, String postId) => demo.markRead(id, postId);
}

final class _Picker implements PhotoPicker {
  const _Picker();

  @override
  Future<String?> pick() async => '/tmp/cover.jpg';
}

void main() {
  late DemoDiscoveryRepository discovery;
  late _Communities communities;
  late List<HomeDestination> opened;
  late int closed;
  late int ended;

  setUpAll(loadFonts);

  setUp(() {
    discovery = DemoDiscoveryRepository(
      clock: () => harnessNow,
      delay: Duration.zero,
    );
    communities = _Communities(DemoCommunityRepository(discovery));
    opened = [];
    closed = 0;
    ended = 0;
  });

  void close() => closed++;
  void end() => ended++;

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) {
    final items = DemoItemRepository(discovery);
    return showPage(
      tester,
      page,
      isDark: isDark,
      scale: scale,
      size: size,
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(discovery),
        itemRepositoryProvider.overrideWithValue(items),
        safetyRepositoryProvider.overrideWithValue(items),
        listRepositoryProvider.overrideWithValue(DemoListRepository(discovery)),
        savedRepositoryProvider.overrideWithValue(
          DemoSavedRepository(discovery),
        ),
        peopleRepositoryProvider.overrideWithValue(
          DemoPeopleRepository(discovery),
        ),
        connectionRepositoryProvider.overrideWithValue(
          DemoConnectionRepository(discovery),
        ),
        profileRepositoryProvider.overrideWithValue(
          DemoProfileRepository(discovery),
        ),
        planHostProvider.overrideWithValue(DemoPlanHost(discovery)),
        communityPostsProvider.overrideWithValue(communities),
        communityPeopleProvider.overrideWithValue(communities.demo),
        communityMakerProvider.overrideWithValue(communities),
        photoPickerProvider.overrideWithValue(const _Picker()),
      ],
    );
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text).last);

  Future<void> write(WidgetTester tester, int index, String text) async {
    await tester.enterText(find.byType(EditableText).at(index), text);
    await tester.pumpAndSettle();
  }

  Widget tab() => CommunitiesPage(onOpen: opened.add, onSessionEnded: end);
  Widget community(String id) => CommunityPage(
    communityId: id,
    onOpen: opened.add,
    onClose: close,
    onSessionEnded: end,
  );
  Widget people(
    String id, [
    CommunityPeopleList first = CommunityPeopleList.accepted,
  ]) => CommunityPeoplePage(
    communityId: id,
    first: first,
    onOpen: opened.add,
    onBack: close,
    onSessionEnded: end,
  );
  Widget make({String? draftId}) => MakeCommunityPage(
    draftId: draftId,
    onOpen: opened.add,
    onClose: close,
    onOpenCommunity: (id) =>
        opened.add(CommunityPartDestination(id, CommunityPart.about)),
    onFinishProfile: () => opened.add(const FinishProfileDestination()),
    onSessionEnded: end,
  );
  Widget answer(CommunityAnswer answer) => CommunityAnswerPage(
    communityId: 'readers',
    answer: answer,
    onClose: close,
    onFinishProfile: () {},
    onSessionEnded: end,
  );
  Widget writing() => WritePostPage(
    communityId: 'cyclists',
    onClose: close,
    onFinishProfile: () {},
    onSessionEnded: end,
  );
  Widget post(String id) => PostPage(
    postId: id,
    onOpen: opened.add,
    onBack: close,
    onSessionEnded: end,
  );

  group('the tab', () {
    testWidgets('shows what waits, then the own, then the city once', (
      tester,
    ) async {
      await show(tester, tab());
      expect(find.text('You are invited'), findsOneWidget);
      expect(find.text('3 people want to join'), findsOneWidget);
      expect(find.text('3 new posts'), findsOneWidget);
      expect(find.text('In Bharatpur'), findsOneWidget);
      // One in the row that waits, one as a tile.
      expect(find.text('Sunday Readers'), findsNWidgets(2));
      expect(find.text('Weekend Cyclists'), findsOneWidget);

      await tap(tester, find.text('Answer'));
      final part = opened.single as CommunityPartDestination;
      expect(part.communityId, 'readers');
      expect(part.part, CommunityPart.requests);
      await tap(tester, find.text('Make one'));
      expect(opened.last, isA<MakeCommunityDestination>());
    });

    testWidgets('narrows the city to one kind', (tester) async {
      await show(tester, tab());
      await tap(tester, find.text('Board games').first);
      expect(find.text('Tuesday Board Games'), findsOneWidget);
      expect(find.text('Home Bakers'), findsNothing);
      expect(find.text('Weekend Cyclists'), findsOneWidget);
    });

    testWidgets('invites to make the first one', (tester) async {
      discovery.communities.clear();
      await show(tester, tab());
      expect(find.text('None here yet'), findsOneWidget);
      expect(find.text('Make one'), findsNothing);
      await tapText(tester, 'Make a community');
      expect(opened.single, isA<MakeCommunityDestination>());
    });
  });

  group('the page', () {
    testWidgets('of a visitor shows the rules before joining', (tester) async {
      await show(tester, community('bakers'));
      expect(find.text('Write to everyone'), findsNothing);
      await tapText(tester, 'Join');
      expect(
        find.text('Share what you tried, not only what worked. No selling.'),
        findsOneWidget,
      );
      await tapText(tester, 'Join');
      expect(find.text('Write to everyone'), findsOneWidget);
    });

    testWidgets('of a private one keeps its posts to members', (tester) async {
      await show(tester, community('film-circle'));
      expect(
        find.text('Only members read what is written here.'),
        findsOneWidget,
      );
      await tapText(tester, 'Ask to join');
      await tapText(tester, 'Ask to join');
      expect(
        find.text('You asked to join. An admin will answer.'),
        findsOneWidget,
      );
    });

    testWidgets('is left after a question', (tester) async {
      await show(tester, community('cyclists'));
      await tap(tester, find.bySemanticsLabel('More about Weekend Cyclists'));
      await tapText(tester, 'Leave community');
      await tapText(tester, 'Leave community');
      expect(find.text('You left Weekend Cyclists.'), findsOneWidget);
    });

    testWidgets('of an owner asks who comes next', (tester) async {
      await show(tester, community('readers'));
      await tap(tester, find.bySemanticsLabel('More about Sunday Readers'));
      await tapText(tester, 'Leave community');
      expect(find.text('Hand it over first'), findsOneWidget);
      await tapText(tester, 'Choose a person');
      expect(
        (opened.single as CommunityPartDestination).part,
        CommunityPart.people,
      );
    });

    testWidgets('that is not there gives no reason', (tester) async {
      await show(tester, community('nowhere'));
      expect(find.text('Not available'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('a post', () {
    testWidgets('that failed keeps its words and its id', (tester) async {
      await show(tester, writing());
      await write(tester, 0, 'Who has a spare light?');
      communities.failure = _offline;
      await tapText(tester, 'Post');
      expect(closed, 0);
      expect(find.text('You are offline. Your text is kept.'), findsOneWidget);
      await tapText(tester, 'Post');
      expect(closed, 1);
      expect(communities.calls, hasLength(2));
      expect(communities.calls.toSet(), hasLength(1));
    });

    testWidgets('is not lost without a question', (tester) async {
      await show(tester, writing());
      await write(tester, 0, 'Half a thought');
      await tap(tester, find.bySemanticsLabel('Close'));
      expect(closed, 0);
      expect(find.text('Leave without posting?'), findsOneWidget);
    });

    testWidgets('shows its replies and takes one more', (tester) async {
      await show(tester, post('road'));
      expect(find.text('3 replies'), findsOneWidget);
      await write(tester, 0, 'Me too');
      await tap(tester, find.bySemanticsLabel('Reply'));
      expect(find.text('Me too'), findsOneWidget);
      expect(find.text('4 replies'), findsOneWidget);
    });
  });

  group('people', () {
    testWidgets('who asked are answered in place', (tester) async {
      await show(tester, people('readers', CommunityPeopleList.pending));
      expect(find.text('3 requests'), findsOneWidget);
      await tap(tester, find.text('Accept').first);
      expect(find.text('2 requests'), findsOneWidget);
    });

    testWidgets('of a plain member are a list to look at', (tester) async {
      await show(tester, people('cyclists'));
      expect(find.text('48 members'), findsOneWidget);
      expect(find.text('Invite'), findsNothing);
      expect(find.text('Banned'), findsNothing);
    });

    testWidgets('are invited from the connections', (tester) async {
      await show(
        tester,
        CommunityInvitePage(
          communityId: 'readers',
          onOpen: opened.add,
          onClose: close,
          onSessionEnded: end,
        ),
      );
      final before = find.text('Invite').evaluate().length;
      await tap(tester, find.text('Invite').first);
      expect(find.text('Invite'), findsNWidgets(before - 1));
    });
  });

  testWidgets('its plans lead to a new one for its members', (tester) async {
    await show(
      tester,
      CommunityPlansPage(
        communityId: 'cyclists',
        onOpen: opened.add,
        onBack: close,
        onSessionEnded: end,
      ),
    );
    expect(find.text('Sunrise hike'), findsOneWidget);
    await tapText(tester, 'Make a plan');
    expect((opened.single as MakePlanDestination).community, (
      id: 'cyclists',
      name: 'Weekend Cyclists',
    ));
  });

  group('making one', () {
    Future<void> fill(WidgetTester tester, {String rules = 'None.'}) async {
      await write(tester, 0, 'River swimmers');
      await tapText(tester, 'Sports');
      await tapText(tester, 'Next');
      await write(tester, 0, 'We swim when it is warm.');
      await write(tester, 1, rules);
      await tapText(tester, 'Next');
      expect(find.text('Bharatpur'), findsOneWidget);
      await tapText(tester, 'Next');
      await tapText(tester, 'See how it looks');
    }

    testWidgets('sends it to the team at the very end', (tester) async {
      await show(tester, make());
      await fill(tester);
      expect(communities.calls, isEmpty);
      await tapText(tester, 'Send');
      expect(communities.calls, ['create', 'publish']);
      expect(find.text('Our team is looking at it'), findsOneWidget);
      await tapText(tester, 'See your community');
      expect(opened, hasLength(1));
    });

    testWidgets('never makes a second one after a lost answer', (tester) async {
      communities.losesDraft = true;
      final before = discovery.communities.length;
      await show(tester, make());
      await fill(tester);
      await tapText(tester, 'Send');
      expect(find.text('Our team is looking at it'), findsNothing);
      await tapText(tester, 'Send');
      expect(find.text('Our team is looking at it'), findsOneWidget);
      expect(discovery.communities, hasLength(before + 1));
    });

    testWidgets('goes on from the draft when only sending failed', (
      tester,
    ) async {
      await show(tester, make());
      await fill(tester);
      await tapText(tester, 'Add photo');
      expect(
        (opened.single as CommunityPartDestination).part,
        CommunityPart.cover,
      );
      communities.failure = _offline;
      await tapText(tester, 'Send');
      await tapText(tester, 'Send');
      expect(communities.calls, ['create', 'publish', 'publish']);
    });

    testWidgets('leads back to the words that were refused', (tester) async {
      await show(tester, make());
      await fill(tester, rules: 'Call 9841234567');
      await tapText(tester, 'Send');
      expect(find.text('Community, 2 of 4'), findsOneWidget);
      expect(find.text('Call 9841234567'), findsOneWidget);
      expect(find.text('River swimmers'), findsNothing);
    });

    testWidgets('waits a day for the second one', (tester) async {
      await tester.runAsync(
        () => communities.demo.create(
          const CommunityForm(name: 'First', category: 'sports'),
        ),
      );
      await show(tester, make());
      await fill(tester);
      await tapText(tester, 'Send');
      expect(find.text('One new community a day'), findsOneWidget);
      await tapText(tester, 'Okay');
      expect(find.text('River swimmers'), findsOneWidget);
    });

    testWidgets('asks before the answers are lost', (tester) async {
      await show(tester, make());
      await write(tester, 0, 'River');
      await tap(tester, find.bySemanticsLabel('Close'));
      expect(closed, 0);
      expect(find.text('Leave without saving?'), findsOneWidget);
    });

    testWidgets('goes on with a draft', (tester) async {
      await show(tester, make(draftId: 'morning-swim'));
      expect(find.text('Morning Swim'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tapText(tester, 'Next');
      }
      await tapText(tester, 'See how it looks');
      await tapText(tester, 'Send');
      expect(communities.calls, ['publish']);
    });
  });

  group('editing', () {
    testWidgets('says that new words wait for the team', (tester) async {
      await show(tester, answer(CommunityAnswer.name));
      await write(tester, 0, 'Late Readers');
      await tapText(tester, 'Save');
      expect(closed, 1);
      expect(find.text('Sent to our team.'), findsOneWidget);
      await show(
        tester,
        EditCommunityPage(
          communityId: 'readers',
          onOpen: opened.add,
          onBack: close,
          onSessionEnded: end,
        ),
      );
      expect(find.text('Late Readers'), findsOneWidget);
      expect(find.text('Our team is looking at the new text'), findsOneWidget);
    });

    testWidgets('changes joining at once', (tester) async {
      await show(tester, answer(CommunityAnswer.joining));
      await tapText(tester, 'They join at once');
      await tapText(tester, 'Save');
      expect(find.text('Saved.'), findsOneWidget);
      expect(discovery.communities['readers']!.form.joining, JoiningRule.open);
    });

    testWidgets('keeps what was refused and says why', (tester) async {
      await show(tester, answer(CommunityAnswer.about));
      await write(tester, 0, 'Call 9841234567');
      await tapText(tester, 'Save');
      expect(closed, 0);
      expect(find.text('Call 9841234567'), findsOneWidget);
    });

    testWidgets('a new photo waits for the team', (tester) async {
      await show(
        tester,
        CommunityCoverPage(
          communityId: 'morning-swim',
          onBack: close,
          onFinishProfile: () {},
          onSessionEnded: end,
        ),
      );
      await tester.tap(find.text('Choose a photo'));
      await tester.pumpAndSettle();
      expect(communities.calls, ['cover /tmp/cover.jpg']);
    });
  });

  group('every page fits', () {
    final pages = <String, Widget Function()>{
      'the tab': tab,
      'a member': () => community('cyclists'),
      'an owner': () => community('readers'),
      'a visitor': () => community('film-circle'),
      'a draft': () => community('morning-swim'),
      'about': () => CommunityAboutPage(
        communityId: 'readers',
        onOpen: opened.add,
        onBack: close,
        onSessionEnded: end,
      ),
      'a post': () => post('road'),
      'writing': writing,
      'the members': () => people('readers'),
      'the requests': () => people('readers', CommunityPeopleList.pending),
      'making one': make,
      'editing': () => EditCommunityPage(
        communityId: 'readers',
        onOpen: opened.add,
        onBack: close,
        onSessionEnded: end,
      ),
      for (final one in CommunityAnswer.values)
        'the answer ${one.name}': () => answer(one),
    };
    for (final (:name, :isDark, :scale, :size) in looks) {
      testWidgets(name, (tester) async {
        for (final MapEntry(key: page, value: build) in pages.entries) {
          await show(tester, build(), isDark: isDark, scale: scale, size: size);
          expect(tester.takeException(), isNull, reason: page);
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });
}
