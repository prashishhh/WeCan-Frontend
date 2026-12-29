import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/connection_repository.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';

/// Answers at once with what a test puts in it, and writes down each call
/// that changes something.
final class FakePeopleRepository implements PeopleRepository {
  bool cardsAreOn = true;

  /// The list, page by page.
  List<List<Person>> pages = [[]];

  /// What the server hands out next, a few cards at a time.
  List<List<Person>> decks = [];
  List<PersonProfile> profiles = [];
  NewConnection? connection;

  AppException? listFailure;
  AppException? cardsFailure;
  AppException? personFailure;
  AppException? choiceFailure;

  /// Every filter that was asked for, and every username that was tried.
  final filters = <PeopleFilter>[];
  final tried = <String>[];
  final log = <String>[];
  int cardLoads = 0;

  @override
  Future<bool> hasCards() async => cardsAreOn;

  @override
  Future<ListPage<Person>> people(PeopleFilter filter, {String? cursor}) async {
    filters.add(filter);
    if (listFailure case final failure?) throw failure;
    final index = cursor == null ? 0 : int.parse(cursor);
    return ListPage(
      pages[index],
      nextCursor: index + 1 < pages.length ? '${index + 1}' : null,
    );
  }

  @override
  Future<List<Person>> cards(PeopleFilter filter) async {
    cardLoads++;
    if (cardsFailure case final failure?) throw failure;
    return decks.isEmpty ? const [] : decks.removeAt(0);
  }

  @override
  Future<PersonProfile> person(String userId) async {
    if (personFailure case final failure?) throw failure;
    return profiles.firstWhere(
      (profile) => profile.person.id == userId,
      orElse: () => throw const AppException(AppFailure.notFound),
    );
  }

  @override
  Future<PersonProfile> byUsername(String username) async {
    tried.add(username);
    if (personFailure case final failure?) throw failure;
    return profiles.firstWhere(
      (profile) => profile.person.username == username,
      orElse: () => throw const AppException(AppFailure.notFound),
    );
  }

  @override
  Future<NewConnection?> choose(String userId, PersonChoice choice) async {
    log.add('${choice.name} $userId');
    if (choiceFailure case final failure?) throw failure;
    return choice == PersonChoice.connect ? connection : null;
  }

  @override
  Future<void> undoChoice(String userId) async {
    log.add('undo $userId');
    if (choiceFailure case final failure?) throw failure;
  }
}

/// Requests and connections, with every change written down.
final class FakeConnectionRepository implements ConnectionRepository {
  List<ConnectionRequest> received = [];
  List<ConnectionRequest> sent = [];
  List<Connection> all = [];

  AppException? loadFailure;
  AppException? changeFailure;
  final log = <String>[];

  void _change(String change) {
    log.add(change);
    if (changeFailure case final failure?) throw failure;
  }

  @override
  Future<String> send(String userId, {String? introduction}) async {
    _change(['send $userId', ?introduction].join(': '));
    return 'r-$userId';
  }

  @override
  Future<ListPage<ConnectionRequest>> requests(
    RequestDirection direction, {
    String? cursor,
  }) async {
    if (loadFailure case final failure?) throw failure;
    return ListPage(switch (direction) {
      RequestDirection.received => [...received],
      RequestDirection.sent => [...sent],
    });
  }

  @override
  Future<String> accept(String requestId) async {
    _change('accept $requestId');
    return 'chat-$requestId';
  }

  @override
  Future<void> decline(String requestId) async => _change('decline $requestId');

  @override
  Future<void> cancel(String requestId) async => _change('cancel $requestId');

  @override
  Future<ListPage<Connection>> connections({String? cursor}) async {
    if (loadFailure case final failure?) throw failure;
    return ListPage([...all]);
  }

  @override
  Future<void> remove(String connectionId) async =>
      _change('remove $connectionId');
}

/// Remembers the last choice of view as long as the test runs.
final class FakePeopleViewStore implements PeopleViewStore {
  PeopleView view = PeopleView.list;

  @override
  Future<PeopleView> read() async => view;

  @override
  Future<void> write(PeopleView view) async => this.view = view;
}
