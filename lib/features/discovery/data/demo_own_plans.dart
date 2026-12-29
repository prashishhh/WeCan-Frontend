import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// The sample plans of the person: what they joined in the demo, and a few
/// that nobody else can find, such as a draft and plans that are over.
final class DemoOwnPlans {
  const DemoOwnPlans(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;
  DemoGroups get _groups => DemoGroups(_discovery);

  /// The name on the person's own plans.
  static const ownName = 'Maya';

  static const _length = Duration(hours: 3);
  static const _groupPrefix = 'group-';

  static const _registered = {'hike': (42, 60)};
  static const _others = (12, 40);

  /// How many registered for the event [id], and how many fit.
  (int, int) seatsOf(String id) {
    if (_state.made[id] case final made?) {
      return (made.guests.length, made.form.capacity);
    }
    return _registered[id] ?? _others;
  }

  /// Everything of [type] in one period, in the backend's order.
  List<OwnPlan> of(PlanType type, PlanPeriod period) {
    final plans = switch (type) {
      PlanType.activity => _activities(period),
      PlanType.event => _events(period),
    };
    if (!_discovery.isNewcomer) return plans;
    // The samples belong to somebody who has been here for a while.
    return [
      for (final plan in plans)
        if (_state.made.containsKey(plan.id) ||
            _state.joined.contains(plan.ref) ||
            _state.asked.contains(plan.ref))
          plan,
    ];
  }

  /// The person's side of [ref], or null when they have nothing to do with
  /// it.
  OwnPlan? find(ItemRef ref) {
    final type = switch (ref.type) {
      ItemType.activity => PlanType.activity,
      ItemType.event => PlanType.event,
      _ => null,
    };
    if (type == null) return null;
    return [for (final period in PlanPeriod.values) ...of(type, period)]
        .where((plan) => plan.id == ref.id)
        .firstOrNull;
  }

  /// The activity whose group chat is [conversationId]. Null when it is no
  /// group chat, or the person is not in it.
  OwnPlan? ofChat(String conversationId) =>
      [for (final period in PlanPeriod.values) ...of(PlanType.activity, period)]
          .where((plan) => plan.conversationId == conversationId)
          .firstOrNull;

  /// Sample things that only the person's own list leads to.
  List<DiscoveryItem> get hidden => [
    for (final (item, _, _) in _hiddenActivities) item,
    for (final (item, _, _) in _hiddenEvents) item,
  ];

  List<(Activity, PlanRole, PlanStatus)> get _hiddenActivities => [
    for (final MapEntry(key: id, value: DemoPlan(:form, :status))
        in _state.made.entries)
      if (form.type == PlanType.activity)
        (
          Activity(
            id: id,
            title: form.title.trim(),
            startsAt: form.startsAt,
            hostName: ownName,
            hostPhoto: _discovery.profile.mainPhoto,
            capacity: form.capacity,
            going: _groups.count(id, MemberStatus.accepted) + 1,
          ),
          PlanRole.host,
          status,
        ),
    (
      Activity(
        id: 'tea-walk',
        title: 'Tea garden walk',
        startsAt: _discovery.day(-3, 9),
        hostName: 'Riya',
        hostPhoto: _discovery.photo('riya'),
        capacity: 6,
        going: 5,
      ),
      PlanRole.accepted,
      PlanStatus.completed,
    ),
    (
      Activity(
        id: 'breakfast',
        title: 'Breakfast and books',
        startsAt: _discovery.day(-9, 8),
        hostName: ownName,
        hostPhoto: _discovery.photo('me'),
        capacity: 4,
        going: 4,
      ),
      PlanRole.host,
      PlanStatus.completed,
    ),
    (
      Activity(
        id: 'kites',
        title: 'Kite afternoon',
        startsAt: _discovery.day(-12, 15),
        hostName: 'Suman',
        hostPhoto: _discovery.photo('suman'),
        capacity: 8,
        going: 3,
      ),
      PlanRole.accepted,
      PlanStatus.cancelled,
    ),
  ];

  List<(Event, PlanRole, PlanStatus)> get _hiddenEvents => [
    for (final MapEntry(key: id, value: DemoPlan(:form, :status, :cover))
        in _state.made.entries)
      if (form.type == PlanType.event)
        (
          Event(
            id: id,
            title: form.title.trim(),
            startsAt: form.startsAt,
            cover: cover,
          ),
          PlanRole.organizer,
          status,
        ),
    (
      Event(
        id: 'poetry',
        title: 'Poetry evening',
        startsAt: _discovery.day(-6, 18),
        cover: _discovery.photo('cafe'),
      ),
      PlanRole.registered,
      PlanStatus.completed,
    ),
  ];

  List<OwnPlan> _activities(PlanPeriod period) {
    if (period == PlanPeriod.past) {
      return [
        for (final (item, role, status) in _hiddenActivities)
          if (_isOver(status)) _activity(item, role, status),
      ];
    }
    return [
      for (final item in _discovery.all(ItemType.activity).cast<Activity>())
        if (_roleIn(ItemRef.of(item)) case final role?)
          _activity(item, role, PlanStatus.published),
      for (final (item, role, status) in _hiddenActivities)
        if (!_isOver(status)) _activity(item, role, status),
    ]..sort(_soonestFirst);
  }

  List<OwnPlan> _events(PlanPeriod period) => [
    if (period == PlanPeriod.current)
      for (final item in _discovery.all(ItemType.event).cast<Event>())
        if (_state.joined.contains(ItemRef.of(item)))
          _event(item, PlanRole.registered, PlanStatus.published),
    for (final (item, role, status) in _hiddenEvents)
      if (_isOver(status) == (period == PlanPeriod.past))
        _event(item, role, status),
  ]..sort(period == PlanPeriod.past ? _latestFirst : _soonestFirst);

  PlanRole? _roleIn(ItemRef ref) {
    if (_state.joined.contains(ref)) return PlanRole.accepted;
    if (_state.asked.contains(ref)) return PlanRole.pending;
    if (_state.invitations.contains(ref)) return PlanRole.invited;
    return null;
  }

  OwnPlan _activity(Activity item, PlanRole role, PlanStatus status) => OwnPlan(
    id: item.id,
    type: PlanType.activity,
    title: item.title,
    startsAt: item.startsAt,
    endsAt: endOf(item.id, item.startsAt),
    status: status,
    role: role,
    hostName: item.hostName,
    hostPhoto: item.hostPhoto,
    waiting: _state.made.containsKey(item.id) && status == PlanStatus.published
        ? _groups.count(item.id, MemberStatus.pending)
        : 0,
    going: item.going,
    capacity: item.capacity,
    conversationId:
        role.isIn &&
            (status == PlanStatus.published || status == PlanStatus.cancelled)
        ? '$_groupPrefix${item.id}'
        : null,
  );

  OwnPlan _event(Event item, PlanRole role, PlanStatus status) {
    final (going, capacity) = seatsOf(item.id);
    return OwnPlan(
      id: item.id,
      type: PlanType.event,
      title: item.title,
      startsAt: item.startsAt,
      endsAt: endOf(item.id, item.startsAt),
      status: status,
      role: role,
      cover: item.cover,
      hostName: role == PlanRole.organizer
          ? ownName
          : DemoItemRepository.organizers[item.id],
      going: going,
      capacity: capacity,
    );
  }

  /// When the plan [id] ends.
  DateTime endOf(String id, DateTime startsAt) =>
      _state.made[id]?.form.endsAt ?? startsAt.add(_length);

  static bool _isOver(PlanStatus status) =>
      status == PlanStatus.completed || status == PlanStatus.cancelled;

  static int _soonestFirst(OwnPlan a, OwnPlan b) =>
      a.startsAt.compareTo(b.startsAt);

  static int _latestFirst(OwnPlan a, OwnPlan b) =>
      b.startsAt.compareTo(a.startsAt);
}
