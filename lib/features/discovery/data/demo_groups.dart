import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Who is in the sample activities, who asked and who is invited.
final class DemoGroups {
  const DemoGroups(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;

  /// Names the person themselves among the members.
  static const own = 'me';

  /// Everybody with an invented face, in the order in which they turn up.
  static const _crowd = [
    'riya',
    'suman',
    'kiran',
    'asha',
    'nima',
    'priya',
    'bikash',
  ];

  /// Whoever is not in the crowd turned their profile off, so only the name
  /// is known.
  PlanPerson person(String id) => PlanPerson(
    userId: id,
    isYou: id == own,
    name: id == own ? DemoOwnPlans.ownName : _capital(id),
    username: switch (id) {
      own => 'maya',
      _ when _crowd.contains(id) => id,
      _ => null,
    },
    photo: id == own || _crowd.contains(id) ? _discovery.photo(id) : null,
  );

  static String _capital(String id) =>
      '${id[0].toUpperCase()}${id.substring(1)}';

  /// The people of the person's own activity [id], without the person. The
  /// one from before the demo has some already.
  Map<String, DemoMember> ofOwn(String id) {
    final now = _discovery.clock();
    DemoMember at(MemberStatus status, Duration ago) =>
        (status: status, since: now.subtract(ago));
    return _state.members[id] ??=
        id == DemoDiscoveryRepository.ownActivityId && !_discovery.isNewcomer
        ? {
            'riya': at(MemberStatus.accepted, const Duration(days: 2)),
            'suman': at(MemberStatus.accepted, const Duration(days: 1)),
            'priya': at(MemberStatus.pending, const Duration(hours: 26)),
            'bikash': at(MemberStatus.pending, const Duration(hours: 1)),
            'asha': at(MemberStatus.pending, const Duration(minutes: 12)),
          }
        : {};
  }

  /// How many people of the own activity [id] have [status]. The host is
  /// not counted.
  int count(String id, MemberStatus status) =>
      ofOwn(id).entries
          .where((one) => one.value.status == status && _isThere(one.key))
          .length;

  /// The members of an activity that somebody else hosts: its host first,
  /// then the person, then as many others as the card says.
  List<PlanMember> ofOthers(ItemRef ref) {
    final item = _discovery.find(ref);
    if (item is! Activity) return const [];
    final host = item.hostName.toLowerCase();
    final others = [
      for (final id in _crowd)
        if (id != host) id,
    ];
    final since = _discovery.clock().subtract(const Duration(days: 3));
    return [
      for (final (index, id) in [host, own, ...others].take(item.going).indexed)
        if (_isThere(id))
          PlanMember(
            person: person(id),
            status: MemberStatus.accepted,
            since: since.add(Duration(hours: index)),
          ),
    ];
  }

  bool _isThere(String id) => !_state.blocked.contains(id);

  /// The own activity's people with [status], the host first and the
  /// others in the order they came.
  List<PlanMember> listOfOwn(String id, MemberStatus status) {
    final people = [
      for (final MapEntry(key: userId, :value) in ofOwn(id).entries)
        if (value.status == status && _isThere(userId))
          PlanMember(
            person: person(userId),
            status: status,
            since: value.since,
          ),
    ]..sort((a, b) => a.since.compareTo(b.since));
    return [
      if (status == MemberStatus.accepted)
        PlanMember(
          person: person(own),
          status: status,
          since: _discovery.clock().subtract(const Duration(days: 4)),
        ),
      ...people,
    ];
  }
}
