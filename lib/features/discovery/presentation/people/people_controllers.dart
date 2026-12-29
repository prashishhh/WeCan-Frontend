import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';

/// Whether the backend offers people as cards. Without an answer there is
/// only the list, which everybody can use.
final hasCardsProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(peopleRepositoryProvider).hasCards();
  } on AppException {
    return false;
  }
}, retry: (_, _) => null);

/// How the person looked for people the last time.
final peopleViewProvider =
    AsyncNotifierProvider<PeopleViewController, PeopleView>(
      PeopleViewController.new,
      retry: (_, _) => null,
    );

class PeopleViewController extends AsyncNotifier<PeopleView> {
  @override
  Future<PeopleView> build() async =>
      await ref.watch(peopleViewStoreProvider)?.read() ?? PeopleView.list;

  void choose(PeopleView view) {
    state = AsyncData(view);
    ref.read(peopleViewStoreProvider)?.write(view).ignore();
  }
}

/// Whom the person looks for. It is kept in memory only, because it says
/// something about them.
final peopleFilterProvider =
    NotifierProvider<PeopleFilterController, PeopleFilter>(
      PeopleFilterController.new,
    );

class PeopleFilterController extends Notifier<PeopleFilter> {
  @override
  PeopleFilter build() => const PeopleFilter();

  void use(PeopleFilter filter) => state = filter;

  void clear() => state = const PeopleFilter();
}

/// Supplies the list of people. Another filter is another list.
final peopleProvider =
    AsyncNotifierProvider.autoDispose<PeopleController, PagedItems<Person>>(
      PeopleController.new,
      retry: (_, _) => null,
    );

class PeopleController extends PagedController<Person> {
  @override
  Future<PagedItems<Person>> build() {
    ref.watch(peopleFilterProvider);
    return super.build();
  }

  @override
  Future<ListPage<Person>> load(String? cursor) => ref
      .read(peopleRepositoryProvider)
      .people(ref.read(peopleFilterProvider), cursor: cursor);

  @override
  PhotoLinks? photoOf(Person item) => item.photo;

  @override
  String idOf(Person item) => item.id;
}

/// Supplies the page of one person.
final personProvider = AsyncNotifierProvider.autoDispose
    .family<PersonController, PersonProfile, String>(
      PersonController.new,
      retry: (_, _) => null,
    );

class PersonController extends AsyncNotifier<PersonProfile> {
  PersonController(this.userId);

  final String userId;

  @override
  Future<PersonProfile> build() async {
    final profile = await ref.watch(peopleRepositoryProvider).person(userId);
    reloadWhenPhotosExpire(
      ref,
      profile.photos.firstOrNull?.links.expiresAt,
      ref.read(clockProvider)(),
    );
    return profile;
  }

  /// Shows a change between the two without loading the profile again,
  /// which would count towards the profiles somebody may open in an hour.
  void put(ContactState contact, String? contactId) {
    final profile = state.value;
    if (profile == null) return;
    state = AsyncData(
      PersonProfile(
        person: profile.person.withContact(contact, contactId),
        bio: profile.bio,
        interests: profile.interests,
        languages: profile.languages,
        photos: profile.photos,
        request: contact == ContactState.requestReceived
            ? profile.request
            : null,
      ),
    );
  }
}

/// Supplies the requests that wait, one way or the other.
final connectionRequestsProvider = AsyncNotifierProvider.autoDispose
    .family<
      ConnectionRequestsController,
      PagedItems<ConnectionRequest>,
      RequestDirection
    >(ConnectionRequestsController.new, retry: (_, _) => null);

class ConnectionRequestsController extends PagedController<ConnectionRequest> {
  ConnectionRequestsController(this.direction);

  final RequestDirection direction;

  @override
  Future<ListPage<ConnectionRequest>> load(String? cursor) => ref
      .read(connectionRepositoryProvider)
      .requests(direction, cursor: cursor);

  @override
  PhotoLinks? photoOf(ConnectionRequest item) => item.person.photo;

  @override
  String idOf(ConnectionRequest item) => item.id;
}

/// Supplies the people the person is connected with.
final connectionListProvider =
    AsyncNotifierProvider.autoDispose<
      ConnectionListController,
      PagedItems<Connection>
    >(ConnectionListController.new, retry: (_, _) => null);

class ConnectionListController extends PagedController<Connection> {
  @override
  Future<ListPage<Connection>> load(String? cursor) =>
      ref.read(connectionRepositoryProvider).connections(cursor: cursor);

  @override
  PhotoLinks? photoOf(Connection item) => item.person.photo;

  @override
  String idOf(Connection item) => item.id;
}

/// Finds the connection with [userId]. Cards and profiles do not name the
/// chat of two people; only the list of connections does.
Future<Connection> connectionWith(WidgetRef ref, String userId) async {
  if (ref.read(connectionListProvider.exists)) {
    final loaded = ref.read(connectionListProvider).value?.items ?? const [];
    for (final one in loaded) {
      if (one.person.userId == userId) return one;
    }
  }
  final repository = ref.read(connectionRepositoryProvider);
  String? cursor;
  do {
    final page = await repository.connections(cursor: cursor);
    for (final one in page.items) {
      if (one.person.userId == userId) return one;
    }
    cursor = page.nextCursor;
  } while (cursor != null);
  // The connection ended meanwhile.
  throw const AppException(AppFailure.notFound, code: 'not_found');
}
