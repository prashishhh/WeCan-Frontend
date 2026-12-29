import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/alert_repository.dart';
import 'package:we_can/features/discovery/domain/block_list_repository.dart';
import 'package:we_can/features/discovery/domain/chat_repository.dart';
import 'package:we_can/features/discovery/domain/community_maker.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_posts.dart';
import 'package:we_can/features/discovery/domain/connection_repository.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/notice_repository.dart';
import 'package:we_can/features/discovery/domain/notification_repository.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/domain/plan_form_store.dart';
import 'package:we_can/features/discovery/domain/plan_host.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/domain/profile_repository.dart';
import 'package:we_can/features/discovery/domain/safety_repository.dart';
import 'package:we_can/features/discovery/domain/saved_repository.dart';
import 'package:we_can/features/discovery/domain/search_repository.dart';
import 'package:we_can/features/users/domain/account_names.dart';

/// Supplies the discovery repository. Null until the one that talks to the
/// backend exists; the app then keeps its plain signed-in screen as home.
final discoveryRepositoryProvider = Provider<DiscoveryRepository?>(
  (ref) => null,
);

/// Supplies the pages of single things. Supplied together with
/// [discoveryRepositoryProvider].
final itemRepositoryProvider = Provider<ItemRepository>(
  (ref) => throw StateError('ItemRepository must be supplied by the app.'),
);

/// Supplies the whole lists behind the home page. Supplied together with
/// [discoveryRepositoryProvider].
final listRepositoryProvider = Provider<ListRepository>(
  (ref) => throw StateError('ListRepository must be supplied by the app.'),
);

/// Supplies the person's own plans. Supplied together with
/// [discoveryRepositoryProvider].
final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => throw StateError('PlanRepository must be supplied by the app.'),
);

/// Makes the person's own plans. Supplied together with
/// [discoveryRepositoryProvider].
final planMakerProvider = Provider<PlanMaker>(
  (ref) => throw StateError('PlanMaker must be supplied by the app.'),
);

/// Looks after plans that were published. Supplied together with
/// [discoveryRepositoryProvider].
final planHostProvider = Provider<PlanHost>(
  (ref) => throw StateError('PlanHost must be supplied by the app.'),
);

/// Supplies what members of a community write. Supplied together with
/// [discoveryRepositoryProvider], like the two after it.
final communityPostsProvider = Provider<CommunityPosts>(
  (ref) => throw StateError('CommunityPosts must be supplied by the app.'),
);

/// Supplies the people of a community.
final communityPeopleProvider = Provider<CommunityPeople>(
  (ref) => throw StateError('CommunityPeople must be supplied by the app.'),
);

/// Makes and changes the person's own communities.
final communityMakerProvider = Provider<CommunityMaker>(
  (ref) => throw StateError('CommunityMaker must be supplied by the app.'),
);

/// Keeps a half-finished plan. Null keeps it only while its page is open.
final planFormStoreProvider = Provider<PlanFormStore?>((ref) => null);

/// Supplies WE CAN NOW. Supplied together with
/// [discoveryRepositoryProvider].
final nowRepositoryProvider = Provider<NowRepository>(
  (ref) => throw StateError('NowRepository must be supplied by the app.'),
);

/// Supplies the person's chats. Supplied together with
/// [discoveryRepositoryProvider].
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => throw StateError('ChatRepository must be supplied by the app.'),
);

/// Finds people. Supplied together with [discoveryRepositoryProvider].
final peopleRepositoryProvider = Provider<PeopleRepository>(
  (ref) => throw StateError('PeopleRepository must be supplied by the app.'),
);

/// Supplies connection requests and connections. Supplied together with
/// [discoveryRepositoryProvider].
final connectionRepositoryProvider = Provider<ConnectionRepository>(
  (ref) =>
      throw StateError('ConnectionRepository must be supplied by the app.'),
);

/// Remembers whether people show as a list or as cards. Null remembers it
/// only while the app is open.
final peopleViewStoreProvider = Provider<PeopleViewStore?>((ref) => null);

/// Supplies reporting and blocking. Supplied together with
/// [discoveryRepositoryProvider].
final safetyRepositoryProvider = Provider<SafetyRepository>(
  (ref) => throw StateError('SafetyRepository must be supplied by the app.'),
);

/// Supplies what the person saved. Supplied together with
/// [discoveryRepositoryProvider].
final savedRepositoryProvider = Provider<SavedRepository>(
  (ref) => throw StateError('SavedRepository must be supplied by the app.'),
);

/// Supplies the person's notifications. Supplied together with
/// [discoveryRepositoryProvider].
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) =>
      throw StateError('NotificationRepository must be supplied by the app.'),
);

/// Supplies which alerts reach the phone. Supplied together with
/// [discoveryRepositoryProvider], like the two after it.
final alertRepositoryProvider = Provider<AlertRepository>(
  (ref) => throw StateError('AlertRepository must be supplied by the app.'),
);

/// Supplies the people the person blocked.
final blockListRepositoryProvider = Provider<BlockListRepository>(
  (ref) => throw StateError('BlockListRepository must be supplied by the app.'),
);

/// Supplies what the team decided about the person.
final noticeRepositoryProvider = Provider<NoticeRepository>(
  (ref) => throw StateError('NoticeRepository must be supplied by the app.'),
);

/// Supplies the search. Supplied together with
/// [discoveryRepositoryProvider].
final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => throw StateError('SearchRepository must be supplied by the app.'),
);

/// Supplies the person's own profile and photos. Supplied together with
/// [discoveryRepositoryProvider].
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => throw StateError('ProfileRepository must be supplied by the app.'),
);

/// The person's own name and username, which the users feature looks after.
/// The app connects the two.
final ownNamesProvider = FutureProvider.autoDispose<AccountNames>(
  (ref) => throw StateError('The own names must be supplied by the app.'),
  retry: (_, _) => null,
);

/// The current time, refreshed while a screen shows time left.
final currentTimeProvider = NotifierProvider.autoDispose<CurrentTime, DateTime>(
  CurrentTime.new,
);

class CurrentTime extends Notifier<DateTime> {
  static const _step = Duration(seconds: 30);

  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(_step, (_) => state = clock());
    ref.onDispose(timer.cancel);
    return clock();
  }
}

/// Today's date in Nepal. Screens that only say "Today" watch this, so they
/// rebuild at midnight instead of with every tick.
final todayProvider = Provider.autoDispose<DateTime>(
  (ref) => ref.watch(currentTimeProvider.select(NepalTime.dayOf)),
);
