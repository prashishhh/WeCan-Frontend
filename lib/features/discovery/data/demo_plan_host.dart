import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_host.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Looks after the sample plans, with the backend's refusals. Nobody is
/// told anything, and a picked picture stays on the phone.
final class DemoPlanHost implements PlanHost {
  DemoPlanHost(this._discovery) : _groups = DemoGroups(_discovery);

  final DemoDiscoveryRepository _discovery;
  final DemoGroups _groups;

  /// When each update was sent, by the id the app gave it.
  final _sent = <String, DateTime>{};

  DemoParticipation get _state => _discovery.participation;

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  /// The person's own plan [id], which has to be [isOpen] to change who is
  /// in it.
  DemoPlan _own(String id, {bool isOpen = true}) {
    final plan = _state.made[id];
    if (plan == null) throw _gone;
    if (!isOpen) return plan;
    if (plan.status != PlanStatus.published) {
      throw _refuse(
        plan.status == PlanStatus.draft ? 'not_published' : 'activity_closed',
      );
    }
    if (!plan.form.startsAt.isAfter(_discovery.clock())) {
      throw _refuse('already_started');
    }
    return plan;
  }

  static ListPage<T> _page<T>(List<T> all, String? cursor) {
    final start = int.tryParse(cursor ?? '') ?? 0;
    final end = start + ListPage.size;
    return ListPage(
      all.skip(start).take(ListPage.size).toList(),
      nextCursor: end < all.length ? '$end' : null,
    );
  }

  @override
  Future<ListPage<PlanMember>> members(
    String activityId,
    MemberStatus status, {
    String? cursor,
  }) async {
    await _wait();
    if (_state.made.containsKey(activityId)) {
      return _page(_groups.listOfOwn(activityId, status), cursor);
    }
    final ref = ItemRef(ItemType.activity, activityId);
    final role = DemoOwnPlans(_discovery).find(ref)?.role;
    if (!(role?.isIn ?? false) || status != MemberStatus.accepted) {
      throw _gone;
    }
    return _page(_groups.ofOthers(ref), cursor);
  }

  @override
  Future<void> accept(String activityId, String userId) async {
    await _wait();
    final plan = _own(activityId);
    final group = _groups.ofOwn(activityId);
    if (group[userId]?.status != MemberStatus.pending) {
      throw _refuse('request_closed');
    }
    final going = _groups.count(activityId, MemberStatus.accepted) + 1;
    if (going >= plan.form.capacity) throw _refuse('activity_full');
    group[userId] = (status: MemberStatus.accepted, since: _discovery.clock());
  }

  @override
  Future<void> decline(String activityId, String userId) =>
      remove(activityId, userId);

  @override
  Future<void> remove(String activityId, String userId) async {
    await _wait();
    _own(activityId);
    _groups.ofOwn(activityId).remove(userId);
  }

  @override
  Future<void> invite(String activityId, String userId) async {
    await _wait();
    _own(activityId);
    final group = _groups.ofOwn(activityId);
    if (group[userId] case final member?) {
      throw _refuse(switch (member.status) {
        MemberStatus.accepted => 'already_member',
        MemberStatus.pending => 'request_already_waiting',
        MemberStatus.invited => 'already_invited',
      });
    }
    group[userId] = (status: MemberStatus.invited, since: _discovery.clock());
  }

  @override
  Future<ListPage<PlanPerson>> connections({String? cursor}) async {
    await _wait();
    return _page([
      for (final id in _state.connected.keys)
        if (!_state.blocked.contains(id)) _groups.person(id),
    ], cursor);
  }

  @override
  Future<ListPage<EventGuest>> guests(String eventId, {String? cursor}) async {
    await _wait();
    return _page(_own(eventId, isOpen: false).guests, cursor);
  }

  @override
  Future<void> removeGuest(String eventId, String userId) async {
    await _wait();
    _own(eventId).guests.removeWhere((guest) => guest.userId == userId);
  }

  @override
  Future<ListPage<EventUpdate>> updates(
    String eventId, {
    String? cursor,
  }) async {
    await _wait();
    return _page(_state.updates[eventId] ?? const [], cursor);
  }

  @override
  Future<void> sendUpdate(
    String eventId, {
    required String clientUpdateId,
    required String text,
  }) async {
    await _wait();
    if (_sent.containsKey(clientUpdateId)) return;
    final now = _discovery.clock();
    final updates = _state.updates[eventId] ??= [];
    final today = updates.where(
      (one) => now.difference(one.sentAt) < const Duration(days: 1),
    );
    if (today.length >= EventUpdate.aDay) {
      throw const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        code: 'rate_limited',
      );
    }
    _sent[clientUpdateId] = now;
    updates.insert(0, EventUpdate(id: clientUpdateId, text: text, sentAt: now));
  }

  @override
  Future<void> setCover(String eventId, {required String path}) async {
    await _wait();
    final plan = _own(eventId, isOpen: false);
    if (plan.status == PlanStatus.cancelled) throw _refuse('event_closed');
    final link = Uri.file(path).toString();
    plan.newCover = (
      links: PhotoLinks(
        small: link,
        large: link,
        expiresAt: _discovery.clock().add(const Duration(hours: 1)),
      ),
      isRefused: false,
      refusal: null,
    );
  }

  @override
  Future<void> removeCover(String eventId) async {
    await _wait();
    _own(eventId, isOpen: false)
      ..cover = null
      ..newCover = null;
  }
}
