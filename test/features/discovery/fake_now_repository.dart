import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';

/// Answers at once with what a test puts in it, and writes down each change.
final class FakeNowRepository implements NowRepository {
  FakeNowRepository(this.answer);

  OwnNow answer;

  /// How the person stands after a change that worked.
  OwnNow? next;
  AppException? loadFailure;
  AppException? changeFailure;
  AppException? categoriesFailure;

  /// Pages by the cursor that asks for them; null is the first.
  Map<String?, ListPage<FreePerson>> people = {null: const ListPage([])};
  bool nextPageFails = false;
  List<NowInvitation> received = [];
  List<NowInvitation> sent = [];

  NowChoices? started;

  /// Each change that was sent, in words.
  final log = <String>[];

  /// The cursor of each page of people that was asked for.
  final asked = <String?>[];

  final _signals = StreamController<void>.broadcast(sync: true);

  /// Tells the app that something changed on the server.
  void signal() => _signals.add(null);

  @override
  Stream<void> get changes => _signals.stream;

  static const _gone = AppException(AppFailure.notFound, statusCode: 404);

  Future<void> _change(String change) async {
    log.add(change);
    if (changeFailure case final failure?) throw failure;
    if (next case final next?) answer = next;
  }

  @override
  Future<OwnNow> own() async {
    if (loadFailure case final failure?) throw failure;
    return answer;
  }

  @override
  Future<List<Choice>> categories() async {
    if (categoriesFailure case final failure?) throw failure;
    return const [
      Choice(code: 'food', name: 'Food'),
      Choice(code: 'music', name: 'Music'),
    ];
  }

  @override
  Future<void> start(NowChoices choices) {
    started = choices;
    return _change('start');
  }

  @override
  Future<void> pause(String sessionId) => _change('pause $sessionId');

  @override
  Future<void> resume(String sessionId) => _change('resume $sessionId');

  @override
  Future<void> extend(String sessionId, {required int minutes}) =>
      _change('extend $sessionId to $minutes');

  @override
  Future<void> end(String sessionId) => _change('end $sessionId');

  @override
  Future<ListPage<FreePerson>> freePeople({String? cursor}) async {
    asked.add(cursor);
    if (loadFailure case final failure?) throw failure;
    if (nextPageFails && cursor != null) {
      throw const AppException(AppFailure.timeout);
    }
    return people[cursor]!;
  }

  @override
  Future<FreePerson> freePerson(String sessionId) async {
    if (loadFailure case final failure?) throw failure;
    return people.values
            .expand((page) => page.items)
            .where((one) => one.sessionId == sessionId)
            .firstOrNull ??
        (throw _gone);
  }

  @override
  Future<void> invite(String sessionId, {String note = ''}) =>
      _change('invite $sessionId: $note');

  @override
  Future<ListPage<NowInvitation>> invitations(
    NowDirection direction, {
    String? cursor,
  }) async {
    if (loadFailure case final failure?) throw failure;
    return ListPage(switch (direction) {
      NowDirection.received => received,
      NowDirection.sent => sent,
    });
  }

  @override
  Future<NowInvitation> invitation(String invitationId) async =>
      [
        ...received,
        ...sent,
      ].where((one) => one.id == invitationId).firstOrNull ??
      (throw _gone);

  @override
  Future<void> accept(String invitationId) => _change('accept $invitationId');

  @override
  Future<void> decline(String invitationId) => _change('decline $invitationId');

  @override
  Future<void> cancel(String invitationId) => _change('cancel $invitationId');
}
