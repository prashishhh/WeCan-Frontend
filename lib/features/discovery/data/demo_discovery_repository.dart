import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// Sample data for trying the home page without a server. The people,
/// plans and groups are invented and the pictures are stock photos.
///
/// Dates are counted from the current day, so the page always looks fresh.
final class DemoDiscoveryRepository implements DiscoveryRepository {
  DemoDiscoveryRepository({
    required this.clock,
    this.isNewcomer = false,
    this.delay = const Duration(milliseconds: 200),
    DemoParticipation? participation,
  }) : participation =
           participation ?? DemoParticipation(isNewcomer: isNewcomer);

  final DateTime Function() clock;

  /// Shows what somebody sees right after signing up: no profile yet, and
  /// nothing planned.
  final bool isNewcomer;

  /// Imitates the network, so the loading state can be seen.
  final Duration delay;

  /// What the person joined, asked for, saved and blocked so far.
  final DemoParticipation participation;

  /// Where the person lives in the demo.
  static const homeArea = _bharatpur;

  static const _bharatpur = Area(
    code: 'bharatpur',
    name: 'Bharatpur',
    district: 'Chitwan',
  );
  static const _kathmandu = Area(
    code: 'kathmandu',
    name: 'Kathmandu',
    district: 'Kathmandu',
  );
  static const _pokhara = Area(
    code: 'pokhara',
    name: 'Pokhara',
    district: 'Kaski',
  );
  static const _areas = [
    _bharatpur,
    _kathmandu,
    _pokhara,
    Area(code: 'dharan', name: 'Dharan', district: 'Sunsari'),
  ];

  static const _volunteering = Choice(
    code: 'volunteering',
    name: 'Volunteering',
  );
  static const _cafe = Choice(code: 'cafe', name: 'Cafés');
  static const _park = Choice(code: 'park', name: 'Parks and gardens');

  @override
  Future<DiscoveryHome> home({Area? area}) async {
    await Future<void>.delayed(delay);
    final chosen = area ?? _bharatpur;
    final here = chosen == _bharatpur;
    return DiscoveryHome(
      area: chosen,
      missing: isNewcomer ? ProfileStep.values : const [],
      unread: isNewcomer ? 0 : 3,
      nowSession: participation.nowSession,
      people: isNewcomer
          ? null
          : [
              for (final person in _people())
                if (!participation.blocked.contains(person.id)) person,
            ],
      activities: here ? _activities() : const [],
      events: here ? _events() : const [],
      communities: here ? _communities() : const [],
      places: _places()[chosen.code] ?? const [],
      opportunities: here ? _opportunities() : const [],
    );
  }

  @override
  Future<List<OwnPlan>> ownPlans() async {
    await Future<void>.delayed(delay);
    if (isNewcomer) return const [];
    return [
      for (final event in _events())
        if (participation.joined.contains(ItemRef.of(event)))
          OwnPlan(
            id: event.id,
            type: PlanType.event,
            title: event.title,
            startsAt: event.startsAt,
            endsAt: event.startsAt.add(_planLength),
            isPublished: true,
            role: PlanRole.registered,
            cover: event.cover,
          ),
      for (final activity in [..._activities(), _ownActivity()])
        if (activity.id == ownActivityId ||
            participation.joined.contains(ItemRef.of(activity)))
          OwnPlan(
            id: activity.id,
            type: PlanType.activity,
            title: activity.title,
            startsAt: activity.startsAt,
            endsAt: activity.startsAt.add(_planLength),
            isPublished: true,
            role: activity.id == ownActivityId
                ? PlanRole.host
                : PlanRole.accepted,
            hostPhoto: activity.hostPhoto,
          ),
    ];
  }

  /// The card of one thing, or null when the demo has none by that name.
  DiscoveryItem? find(ItemRef ref) {
    final items = <DiscoveryItem>[
      ..._people(),
      ..._activities(),
      _ownActivity(),
      ..._events(),
      ..._communities(),
      for (final places in _places().values) ...places,
      ..._opportunities(),
    ];
    return items.where((item) => ItemRef.of(item) == ref).firstOrNull;
  }

  /// The one activity the person hosts themselves.
  static const ownActivityId = 'games';

  static const _planLength = Duration(hours: 3);

  Activity _ownActivity() => Activity(
    id: ownActivityId,
    title: 'Board games night',
    startsAt: _day(6, 17),
    hostName: 'Maya',
    hostPhoto: photo('me'),
    capacity: 8,
    going: 3,
  );

  @override
  Future<PhotoLinks?> ownPhoto() async => isNewcomer ? null : photo('me');

  @override
  Future<List<Area>> searchAreas(String query) async {
    await Future<void>.delayed(delay);
    final text = query.trim().toLowerCase();
    return [
      for (final area in _areas)
        if (area.name.toLowerCase().contains(text) ||
            area.district.toLowerCase().startsWith(text))
          area,
    ];
  }

  /// A time of day in Nepal, [days] from today.
  DateTime _day(int days, int hour, [int minute = 0]) {
    final today = NepalTime.dayOf(clock());
    return NepalTime.at(
      today.year,
      today.month,
      today.day + days,
      hour,
      minute,
    );
  }

  /// The links of one bundled picture.
  PhotoLinks photo(String name) => PhotoLinks(
    small: 'assets/demo/$name.jpg',
    large: 'assets/demo/$name.jpg',
    expiresAt: clock().add(const Duration(hours: 1)),
  );

  List<Person> _people() => [
    Person(
      id: 'asha',
      displayName: 'Asha',
      area: _bharatpur,
      sameArea: true,
      sharedInterests: const ['Crafts', 'Tea'],
      photo: photo('asha'),
    ),
    Person(
      id: 'suman',
      displayName: 'Suman',
      area: _pokhara,
      sameArea: false,
      sharedInterests: const ['Cooking', 'Football'],
      photo: photo('suman'),
    ),
    Person(
      id: 'bikash',
      displayName: 'Bikash',
      area: _bharatpur,
      sameArea: true,
      sharedInterests: const ['Badminton', 'Coffee'],
      photo: photo('bikash'),
    ),
    Person(
      id: 'riya',
      displayName: 'Riya',
      area: _bharatpur,
      sameArea: true,
      sharedInterests: const ['Coffee', 'Books'],
      photo: photo('riya'),
    ),
    Person(
      id: 'kiran',
      displayName: 'Kiran',
      area: _bharatpur,
      sameArea: true,
      sharedInterests: const ['Hiking', 'Films'],
      photo: photo('kiran'),
    ),
    Person(
      id: 'priya',
      displayName: 'Priya',
      area: _kathmandu,
      sameArea: false,
      sharedInterests: const ['Music', 'Languages'],
      photo: photo('priya'),
    ),
  ];

  List<Activity> _activities() => [
    Activity(
      id: 'spice',
      title: 'Spice market walk',
      startsAt: _day(0, 18),
      hostName: 'Asha',
      hostPhoto: photo('asha'),
      capacity: 6,
      going: 4,
    ),
    Activity(
      id: 'badminton',
      title: 'Badminton doubles',
      startsAt: _day(4, 17, 30),
      hostName: 'Bikash',
      hostPhoto: photo('bikash'),
      capacity: 4,
      going: 3,
    ),
    Activity(
      id: 'water',
      title: 'Evening by the water',
      startsAt: _day(5, 17),
      hostName: 'Nima',
      hostPhoto: photo('nima'),
      capacity: 10,
      going: 4,
    ),
  ];

  List<Event> _events() => [
    Event(
      id: 'mic',
      title: 'Open mic night',
      startsAt: _day(0, 19),
      cover: photo('cafe'),
    ),
    Event(
      id: 'hike',
      title: 'Sunrise hike',
      startsAt: _day(1, 5, 30),
      cover: photo('flags'),
    ),
    Event(id: 'craft', title: 'Craft morning', startsAt: _day(3, 7)),
  ];

  List<Community> _communities() => [
    Community(
      id: 'cyclists',
      name: 'Weekend Cyclists',
      category: const Choice(code: 'cycling', name: 'Cycling'),
      members: 128,
      cover: photo('bike'),
    ),
    const Community(
      id: 'bakers',
      name: 'Home Bakers',
      category: Choice(code: 'food', name: 'Food'),
      members: 64,
    ),
  ];

  Map<String, List<Place>> _places() => {
    _bharatpur.code: [
      Place(
        id: 'riverside',
        name: 'Riverside Café',
        category: _cafe,
        area: _bharatpur,
        address: 'River Road',
        cover: photo('place_cafe'),
      ),
      const Place(
        id: 'city-park',
        name: 'City Park',
        category: _park,
        area: _bharatpur,
      ),
      Place(
        id: 'flower-market',
        name: 'Flower Market',
        category: const Choice(code: 'shopping', name: 'Markets and malls'),
        area: _bharatpur,
        address: 'North Gate',
        cover: photo('place_market'),
      ),
      const Place(
        id: 'public-library',
        name: 'Public Library',
        category: Choice(code: 'library', name: 'Libraries'),
        area: _bharatpur,
        address: 'Library Lane',
      ),
    ],
    _kathmandu.code: const [
      Place(
        id: 'garden-of-dreams',
        name: 'Garden of Dreams',
        category: _park,
        area: _kathmandu,
      ),
      Place(
        id: 'ratna-park',
        name: 'Ratna Park',
        category: _park,
        area: _kathmandu,
      ),
    ],
    _pokhara.code: const [
      Place(
        id: 'sarangkot',
        name: 'Sarangkot Viewpoint',
        category: Choice(code: 'viewpoint', name: 'Viewpoints'),
        area: _pokhara,
      ),
    ],
  };

  List<Opportunity> _opportunities() => [
    Opportunity(
      id: 'reading',
      title: 'Saturday reading club',
      category: _volunteering,
      publisherName: 'Book Friends',
      closesAt: _day(14, 18),
    ),
    Opportunity(
      id: 'guitar',
      title: 'Guitar for English lessons',
      category: const Choice(code: 'skill-exchange', name: 'Skill exchange'),
      publisherName: 'Priya',
      closesAt: _day(19, 18),
    ),
    const Opportunity(
      id: 'river-clean-up',
      title: 'River clean-up crew',
      category: _volunteering,
      publisherName: 'Weekend Cyclists',
    ),
  ];
}
