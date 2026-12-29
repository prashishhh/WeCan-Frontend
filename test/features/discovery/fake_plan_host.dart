import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/plan_host.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Answers at once with what a test puts in it, and writes down each change.
final class FakePlanHost implements PlanHost {
  final people = <MemberStatus, List<PlanMember>>{};
  List<PlanPerson> connected = const [];
  List<EventGuest> registered = const [];
  List<EventUpdate> sent = const [];

  /// Thrown by every list.
  AppException? listFailure;

  /// Thrown by every change.
  AppException? changeFailure;
  final changes = <String>[];

  /// The id that each update was sent with.
  final updateIds = <String>[];

  Future<void> _change(String change) async {
    changes.add(change);
    if (changeFailure case final failure?) throw failure;
  }

  Future<ListPage<T>> _list<T>(List<T> items) async {
    if (listFailure case final failure?) throw failure;
    return ListPage(items);
  }

  @override
  Future<ListPage<PlanMember>> members(
    String activityId,
    MemberStatus status, {
    String? cursor,
  }) => _list(people[status] ?? const []);

  @override
  Future<void> accept(String activityId, String userId) =>
      _change('accept $userId');

  @override
  Future<void> decline(String activityId, String userId) =>
      _change('decline $userId');

  @override
  Future<void> remove(String activityId, String userId) =>
      _change('remove $userId');

  @override
  Future<void> invite(String activityId, String userId) =>
      _change('invite $userId');

  @override
  Future<ListPage<PlanPerson>> connections({String? cursor}) =>
      _list(connected);

  @override
  Future<ListPage<EventGuest>> guests(String eventId, {String? cursor}) =>
      _list(registered);

  @override
  Future<void> removeGuest(String eventId, String userId) =>
      _change('remove guest $userId');

  @override
  Future<ListPage<EventUpdate>> updates(String eventId, {String? cursor}) =>
      _list(sent);

  @override
  Future<void> sendUpdate(
    String eventId, {
    required String clientUpdateId,
    required String text,
  }) {
    updateIds.add(clientUpdateId);
    return _change('send $text');
  }

  @override
  Future<void> setCover(String eventId, {required String path}) =>
      _change('cover $path');

  @override
  Future<void> removeCover(String eventId) => _change('remove cover');
}
