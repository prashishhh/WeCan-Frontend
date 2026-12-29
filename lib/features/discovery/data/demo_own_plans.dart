import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// The sample plans of the person: what they joined in the demo, and a few
/// that nobody else can find, such as a draft and plans that are over.
final class DemoOwnPlans {
  const DemoOwnPlans(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;

  /// The name on the person's own plans.
  static const ownName = 'Maya';

  /// A draft from the day before, so that there is one to look at.
  static ({PlanForm form, PlanStatus status}) sampleDraft(DateTime startsAt) =>
      (
        form: PlanForm(
          type: PlanType.activity,
          clientId: sampleDraftId,
          title: 'Card games in the park',
          description: 'Bring a deck if you have one. Beginners are welcome.',
          category: 'board-games',
          area: DemoDiscoveryRepository.homeArea,
          startsAt: startsAt,
          endsAt: startsAt.add(_length),
          capacity: 6,
        ),
        status: PlanStatus.draft,
      );

  static const sampleDraftId = 'card-games';

  static const _length = Duration(hours: 3);
  static const _groupPrefix = 'group-';

  /// How many people wait for an answer on the own activity.
  static const _waiting = 3;

  static const _registered = {'hike': (42, 60), 'open-air-film': (0, 80)};

  /// Everything of [type] in one period, in the backend's order.
  List<OwnPlan> of(PlanType type, PlanPeriod period) {
    if (_discovery.isNewcomer) return const [];
    return switch (type) {
      PlanType.activity => _activities(period),
      PlanType.event => _events(period),
    };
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
  OwnPlan? ofChat(String conversationId) => of(
    PlanType.activity,
    PlanPeriod.current,
  ).where((plan) => plan.conversationId == conversationId).firstOrNull;

  /// Sample things that only the person's own list leads to.
  List<DiscoveryItem> get hidden => [
    for (final (item, _, _) in _hiddenActivities) item,
    for (final (item, _, _) in _hiddenEvents) item,
  ];

  List<(Activity, PlanRole, PlanStatus)> get _hiddenActivities => [
    for (final MapEntry(key: id, value: (:form, :status))
        in _state.made.entries)
      if (form.type == PlanType.activity)
        (
          Activity(
            id: id,
            title: form.title.trim(),
            startsAt: form.startsAt,
            hostName: ownName,
            hostPhoto: _discovery.photo('me'),
            capacity: form.capacity,
            going: 1,
          ),
          PlanRole.host,
          status,
        ),
    (
      Activity(
        id: 'tea-walk',
        title: 'Tea garden walk',
        startsAt: _day(-3, 9),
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
        startsAt: _day(-9, 8),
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
        startsAt: _day(-12, 15),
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
    (
      Event(
        id: 'open-air-film',
        title: 'Open air film night',
        startsAt: _day(13, 18),
      ),
      PlanRole.organizer,
      PlanStatus.waitingForCheck,
    ),
    for (final MapEntry(key: id, value: (:form, :status))
        in _state.made.entries)
      if (form.type == PlanType.event)
        (
          Event(id: id, title: form.title.trim(), startsAt: form.startsAt),
          PlanRole.organizer,
          status,
        ),
    (
      Event(
        id: 'poetry',
        title: 'Poetry evening',
        startsAt: _day(-6, 18),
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
      for (final item in <Activity>[
        ..._discovery.all(ItemType.activity).cast(),
        _discovery.ownActivity,
      ])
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
    if (ref.id == DemoDiscoveryRepository.ownActivityId) return PlanRole.host;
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
    endsAt: _endOf(item.id, item.startsAt),
    status: status,
    role: role,
    hostName: item.hostName,
    hostPhoto: item.hostPhoto,
    waiting: item.id == DemoDiscoveryRepository.ownActivityId ? _waiting : 0,
    going: item.going,
    capacity: item.capacity,
    conversationId: role.isIn && status == PlanStatus.published
        ? '$_groupPrefix${item.id}'
        : null,
  );

  OwnPlan _event(Event item, PlanRole role, PlanStatus status) {
    final (going, capacity) = switch (_state.made[item.id]) {
      final made? => (0, made.form.capacity),
      null => _registered[item.id] ?? (12, 40),
    };
    return OwnPlan(
      id: item.id,
      type: PlanType.event,
      title: item.title,
      startsAt: item.startsAt,
      endsAt: _endOf(item.id, item.startsAt),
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

  DateTime _endOf(String id, DateTime startsAt) =>
      _state.made[id]?.form.endsAt ?? startsAt.add(_length);

  static bool _isOver(PlanStatus status) =>
      status == PlanStatus.completed || status == PlanStatus.cancelled;

  static int _soonestFirst(OwnPlan a, OwnPlan b) =>
      a.startsAt.compareTo(b.startsAt);

  static int _latestFirst(OwnPlan a, OwnPlan b) =>
      b.startsAt.compareTo(a.startsAt);

  DateTime _day(int days, int hour) {
    final today = NepalTime.dayOf(_discovery.clock());
    return NepalTime.at(today.year, today.month, today.day + days, hour);
  }
}
