import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_plan_samples.dart';
import 'package:we_can/features/discovery/data/demo_profile.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';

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
           participation ?? DemoParticipation(isNewcomer: isNewcomer) {
    if (isNewcomer) return;
    this.participation
      ..made.addAll(demoPlansOf(this))
      ..updates.addAll(demoUpdatesAt(clock()));
  }

  final DateTime Function() clock;

  /// Shows what somebody sees right after signing up: no profile yet, and
  /// nothing planned.
  final bool isNewcomer;

  /// Imitates the network, so the loading state can be seen.
  final Duration delay;

  /// What the person joined, asked for, saved and blocked so far.
  final DemoParticipation participation;

  /// What the person says about themselves, and their photos.
  late final DemoProfile profile = isNewcomer
      ? DemoProfile(clock: clock, onChecked: _tellPhotoChecked)
      : DemoProfile(
          clock: clock,
          onChecked: _tellPhotoChecked,
          answers: _answers,
          isVisible: true,
          photos: [
            _sample('me', isMain: true),
            _sample('flags'),
            _sample('bike'),
          ],
        );

  void _tellPhotoChecked() =>
      participation.unread.add(DemoParticipation.photoChecked);

  static const _answers = ProfileAnswers(
    intents: {NowIntent.friendship, NowIntent.exploration},
    interests: {'cycling', 'cooking', 'trekking'},
    area: homeArea,
    bio: 'I cycle early, cook badly and always say yes to a new trail.',
    languages: {'nepali', 'english', 'tharu'},
    showsAge: true,
  );

  ProfilePhoto _sample(String name, {bool isMain = false}) => ProfilePhoto(
    id: name,
    state: PhotoState.approved,
    links: photo(name),
    isMain: isMain,
    showsFace: isMain,
  );

  /// Refuses what the backend refuses to somebody whose profile is not
  /// finished, or with [visible] to somebody who is hidden.
  void needProfile({bool visible = false}) {
    if (profile.missing.isEmpty && (profile.isVisible || !visible)) return;
    throw AppException(
      AppFailure.validation,
      statusCode: 409,
      code: profile.missing.isNotEmpty
          ? 'profile_incomplete'
          : 'profile_hidden',
    );
  }

  /// Where the person lives, as far as they said so.
  Area get ownArea => profile.answers.area ?? homeArea;

  /// Where the person of the samples lives.
  static const homeArea = _bharatpur;

  static const _bharatpur = Area(
    code: 'bharatpur',
    name: 'Bharatpur',
    district: 'Chitwan',
    province: 'Bagmati',
  );
  static const _kathmandu = Area(
    code: 'kathmandu',
    name: 'Kathmandu',
    district: 'Kathmandu',
    province: 'Bagmati',
  );
  static const _pokhara = Area(
    code: 'pokhara',
    name: 'Pokhara',
    district: 'Kaski',
    province: 'Gandaki',
  );
  static const _areas = [
    _bharatpur,
    _kathmandu,
    _pokhara,
    Area(
      code: 'dharan',
      name: 'Dharan',
      district: 'Sunsari',
      province: 'Koshi',
    ),
    Area(
      code: 'bhaktapur',
      name: 'Bhaktapur',
      district: 'Bhaktapur',
      province: 'Bagmati',
    ),
    Area(
      code: 'bhadrapur',
      name: 'Bhadrapur',
      district: 'Jhapa',
      province: 'Koshi',
    ),
    Area(
      code: 'biratnagar',
      name: 'Biratnagar',
      district: 'Morang',
      province: 'Koshi',
    ),
    Area(
      code: 'butwal',
      name: 'Butwal',
      district: 'Rupandehi',
      province: 'Lumbini',
    ),
    Area(
      code: 'lalitpur',
      name: 'Lalitpur',
      district: 'Lalitpur',
      province: 'Bagmati',
    ),
  ];

  /// The backend's categories of activities, communities and WE CAN NOW.
  static const interests = [
    Choice(code: 'arts-and-culture', name: 'Arts and culture'),
    Choice(code: 'board-games', name: 'Board games'),
    Choice(code: 'coffee-and-tea', name: 'Coffee and tea'),
    Choice(code: 'cycling', name: 'Cycling'),
    Choice(code: 'food', name: 'Food'),
    Choice(code: 'hiking-and-trekking', name: 'Hiking and trekking'),
    Choice(code: 'language-practice', name: 'Language practice'),
    Choice(code: 'movies', name: 'Movies'),
    Choice(code: 'music', name: 'Music'),
    Choice(code: 'sightseeing', name: 'Sightseeing'),
    Choice(code: 'sports', name: 'Sports'),
    Choice(code: 'studying', name: 'Studying'),
    Choice(code: 'volunteering', name: 'Volunteering'),
    Choice(code: 'walking-and-running', name: 'Walking and running'),
    Choice(code: 'other', name: 'Something else'),
  ];

  /// The backend's categories of places.
  static const placeCategories = [
    _cafe,
    Choice(code: 'restaurant', name: 'Restaurants'),
    _park,
    Choice(code: 'viewpoint', name: 'Viewpoints'),
    Choice(code: 'culture', name: 'Culture'),
    Choice(code: 'attraction', name: 'Attractions'),
    Choice(code: 'shopping', name: 'Markets and malls'),
    Choice(code: 'sports', name: 'Sports'),
    Choice(code: 'fitness', name: 'Fitness'),
    Choice(code: 'library', name: 'Libraries'),
    Choice(code: 'community-centre', name: 'Community centres'),
    Choice(code: 'coworking', name: 'Coworking'),
  ];

  /// The backend's categories of opportunities.
  static const opportunityCategories = [
    _volunteering,
    Choice(code: 'skill-exchange', name: 'Skill exchange'),
    Choice(code: 'creative-partnership', name: 'Creative partnership'),
    Choice(code: 'project-collaboration', name: 'Project collaboration'),
    Choice(code: 'study', name: 'Study'),
    Choice(code: 'networking', name: 'Networking'),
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
    final chosen = area ?? ownArea;
    final here = chosen == _bharatpur;
    return DiscoveryHome(
      area: chosen,
      missing: profile.missing,
      unread: participation.unread.length,
      nowSession: participation.nowSession,
      people: profile.missing.isNotEmpty
          ? null
          : [
              for (final person in _people())
                if (!participation.blocked.contains(person.id)) person,
            ],
      activities: here ? _counted(_activities()) : const [],
      events: here ? _events() : const [],
      communities: here ? _communities() : const [],
      places: _places()[chosen.code] ?? const [],
      opportunities: here ? _opportunities() : const [],
    );
  }

  @override
  Future<List<OwnPlan>> ownPlans() async {
    await Future<void>.delayed(delay);
    final plans = DemoOwnPlans(this);
    return [
      for (final type in PlanType.values) ...plans.of(type, PlanPeriod.current),
    ];
  }

  /// The whole list of [type], in the order of the backend. The home page
  /// shows only its beginning. Null for [area] means all of Nepal.
  List<DiscoveryItem> all(ItemType type, {Area? area}) {
    final here = area == null || area == _bharatpur;
    return switch (type) {
      ItemType.person => [
        if (profile.missing.isEmpty)
          for (final person in _people())
            if (!participation.blocked.contains(person.id)) person,
      ],
      ItemType.activity =>
        here
            ? (_counted([..._activities(), ..._moreActivities()])
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt)))
            : const [],
      ItemType.event =>
        here
            ? (<Event>[..._events(), ..._moreEvents()]
                ..sort((a, b) => a.startsAt.compareTo(b.startsAt)))
            : const [],
      ItemType.community =>
        here ? [..._communities(), ..._moreCommunities()] : const [],
      ItemType.place => <Place>[
        for (final entry in _places().entries)
          if (area == null || area.code == entry.key) ...entry.value,
        if (here) ..._morePlaces(),
      ]..sort((a, b) => a.name.compareTo(b.name)),
      ItemType.opportunity =>
        here ? [..._opportunities(), ..._moreOpportunities()] : const [],
    };
  }

  /// [activities] with the person among those who go, once they joined.
  List<Activity> _counted(List<Activity> activities) => [
    for (final one in activities)
      if (one.id != DemoParticipation.joinedBefore &&
          participation.joined.contains(ItemRef.of(one)))
        Activity(
          id: one.id,
          title: one.title,
          startsAt: one.startsAt,
          hostName: one.hostName,
          hostPhoto: one.hostPhoto,
          capacity: one.capacity,
          going: one.going + 1,
        )
      else
        one,
  ];

  /// The card of one thing, or null when the demo has none by that name.
  DiscoveryItem? find(ItemRef ref) => [
    ...all(ref.type),
    ...DemoOwnPlans(this).hidden,
  ].where((item) => ItemRef.of(item) == ref).firstOrNull;

  /// The activity the person hosted before the demo began.
  static const ownActivityId = 'games';

  @override
  Future<PhotoLinks?> ownPhoto() async => profile.mainPhoto;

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
  DateTime day(int days, int hour, [int minute = 0]) {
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
      startsAt: day(0, 18),
      hostName: 'Asha',
      hostPhoto: photo('asha'),
      capacity: 6,
      going: 4,
    ),
    Activity(
      id: 'badminton',
      title: 'Badminton doubles',
      startsAt: day(4, 17, 30),
      hostName: 'Bikash',
      hostPhoto: photo('bikash'),
      capacity: 4,
      going: 3,
    ),
    Activity(
      id: 'water',
      title: 'Evening by the water',
      startsAt: day(5, 17),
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
      startsAt: day(0, 19),
      cover: photo('cafe'),
    ),
    Event(
      id: 'hike',
      title: 'Sunrise hike',
      startsAt: day(1, 5, 30),
      cover: photo('flags'),
    ),
    Event(id: 'craft', title: 'Craft morning', startsAt: day(3, 7)),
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
      closesAt: day(14, 18),
    ),
    Opportunity(
      id: 'guitar',
      title: 'Guitar for English lessons',
      category: const Choice(code: 'skill-exchange', name: 'Skill exchange'),
      publisherName: 'Priya',
      closesAt: day(19, 18),
    ),
    const Opportunity(
      id: 'river-clean-up',
      title: 'River clean-up crew',
      category: _volunteering,
      publisherName: 'Weekend Cyclists',
    ),
  ];

  List<Activity> _moreActivities() => [
    Activity(
      id: 'sketching',
      title: 'Sketching in the park',
      startsAt: day(2, 15),
      hostName: 'Riya',
      hostPhoto: photo('riya'),
      capacity: 5,
      going: 2,
    ),
    Activity(
      id: 'football',
      title: 'Five-a-side football',
      startsAt: day(8, 16, 30),
      hostName: 'Suman',
      hostPhoto: photo('suman'),
      capacity: 10,
      going: 9,
    ),
  ];

  List<Event> _moreEvents() => [
    Event(id: 'book-swap', title: 'Winter book swap', startsAt: day(9, 11)),
    Event(
      id: 'ride',
      title: 'Sunday river ride',
      startsAt: day(12, 7),
      cover: photo('bike'),
    ),
  ];

  List<Community> _moreCommunities() => [
    Community(
      id: 'trail-walkers',
      name: 'Trail Walkers',
      category: const Choice(
        code: 'hiking-and-trekking',
        name: 'Hiking and trekking',
      ),
      members: 86,
      cover: photo('flags'),
    ),
    const Community(
      id: 'board-gamers',
      name: 'Tuesday Board Games',
      category: Choice(code: 'board-games', name: 'Board games'),
      members: 31,
    ),
    const Community(
      id: 'film-circle',
      name: 'Film Circle',
      category: Choice(code: 'movies', name: 'Movies'),
      members: 47,
    ),
  ];

  List<Opportunity> _moreOpportunities() => [
    Opportunity(
      id: 'mural',
      title: 'Paint a mural together',
      category: const Choice(
        code: 'creative-partnership',
        name: 'Creative partnership',
      ),
      publisherName: 'Asha',
      closesAt: day(25, 18),
    ),
    const Opportunity(
      id: 'study-group',
      title: 'Evening study group',
      category: Choice(code: 'study', name: 'Study'),
      publisherName: 'Book Friends',
    ),
  ];

  /// Enough invented places for the list to need a second page.
  List<Place> _morePlaces() => [
    for (final (name, code) in const [
      ('Banyan Coffee House', 'cafe'),
      ('Central Badminton Hall', 'sports'),
      ('Corner Bakery', 'cafe'),
      ('Craft Museum', 'culture'),
      ('Desk and Tea', 'coworking'),
      ('East Side Market', 'shopping'),
      ('Family Kitchen', 'restaurant'),
      ('Garden Restaurant', 'restaurant'),
      ('Green Field Park', 'park'),
      ('Hilltop Lookout', 'viewpoint'),
      ('Lakeside Garden', 'park'),
      ('Morning Gym', 'fitness'),
      ('Neighbourhood Hall', 'community-centre'),
      ('Old Bridge', 'attraction'),
      ('Open Air Theatre', 'culture'),
      ('Quiet Reading Room', 'library'),
      ('Station Tea Room', 'cafe'),
      ('Sunset Point', 'viewpoint'),
      ('Swimming Pool', 'sports'),
      ('Town Bazaar', 'shopping'),
      ('Yoga Studio', 'fitness'),
    ])
      Place(
        id: name.toLowerCase().replaceAll(' ', '-'),
        name: name,
        category: placeCategories.firstWhere((one) => one.code == code),
        area: _bharatpur,
        cover: name == 'Banyan Coffee House' ? photo('place_cafe') : null,
      ),
  ];
}
