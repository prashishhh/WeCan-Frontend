import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// The plans the person made before the demo began, one for each way a plan
/// can stand: an activity people ask to join, a draft, and events that are
/// public, being checked and sent back.
Map<String, DemoPlan> demoPlansOf(DemoDiscoveryRepository demo) {
  PlanForm form(
    String id,
    PlanType type, {
    required String title,
    required String description,
    required String category,
    required DateTime startsAt,
    required int capacity,
    String place = '',
    JoiningRule joining = JoiningRule.open,
  }) => PlanForm(
    type: type,
    clientId: id,
    title: title,
    description: description,
    category: category,
    area: DemoDiscoveryRepository.homeArea,
    startsAt: startsAt,
    endsAt: startsAt.add(const Duration(hours: 3)),
    placeText: place,
    capacity: capacity,
    joining: joining,
  );
  return {
    DemoDiscoveryRepository.ownActivityId: DemoPlan(
      form(
        DemoDiscoveryRepository.ownActivityId,
        PlanType.activity,
        title: 'Board games night',
        description: 'Bring a favourite game. Tea is on me.',
        category: 'board-games',
        startsAt: demo.day(6, 17),
        capacity: 6,
        place: 'Riverside Café, upstairs',
        joining: JoiningRule.approval,
      ),
      status: PlanStatus.published,
    ),
    'card-games': DemoPlan(
      form(
        'card-games',
        PlanType.activity,
        title: 'Card games in the park',
        description: 'Bring a deck if you have one. Beginners are welcome.',
        category: 'board-games',
        startsAt: demo.day(10, 16),
        capacity: 6,
      ),
    ),
    'river-music': DemoPlan(
      form(
        'river-music',
        PlanType.event,
        title: 'Music by the river',
        description: 'Three local bands, tea and a sunset.',
        category: 'music',
        startsAt: demo.day(5, 16),
        capacity: 60,
        place: 'Riverside Café, River Road',
      ),
      status: PlanStatus.published,
      cover: demo.photo('cafe'),
      guests: _guests(demo.clock()),
    ),
    'open-air-film': DemoPlan(
      form(
        'open-air-film',
        PlanType.event,
        title: 'Open air film night',
        description: 'A classic under the stars. Bring a blanket.',
        category: 'movies',
        startsAt: demo.day(13, 18),
        capacity: 80,
        place: 'City Park, main lawn',
      ),
      status: PlanStatus.waitingForCheck,
    ),
    'street-food': DemoPlan(
      form(
        'street-food',
        PlanType.event,
        title: 'Street food evening',
        description: 'Come hungry.',
        category: 'food',
        startsAt: demo.day(20, 17),
        capacity: 40,
        place: 'Town Bazaar, north side',
      ),
      refusal:
          'The description does not say what will happen. '
          'Please add a little more.',
    ),
  };
}

/// Enough invented names for a second page.
List<EventGuest> _guests(DateTime now) {
  const first = ['Asha', 'Bikash', 'Kiran', 'Nima', 'Riya', 'Suman', 'Priya'];
  const last = ['Rai', 'Gurung', 'Thapa', 'Sherpa', 'Shah', 'Lama'];
  return [
    for (var index = 0; index < first.length * last.length; index++)
      EventGuest(
        userId: 'guest-$index',
        name:
            '${first[index % first.length]} '
            '${last[(index + index ~/ last.length) % last.length]}',
        registeredAt: now.subtract(Duration(hours: 2 + index * 3)),
      ),
  ];
}

Map<String, List<EventUpdate>> demoUpdatesAt(DateTime now) => {
  'river-music': [
    EventUpdate(
      id: 'river-music-1',
      text: 'We have a piano now, so bring your notes.',
      sentAt: now.subtract(const Duration(days: 1)),
    ),
  ],
  'hike': [
    EventUpdate(
      id: 'hike-2',
      text: 'It will be cold at the top. Bring gloves and a warm layer.',
      sentAt: now.subtract(const Duration(hours: 2)),
    ),
    EventUpdate(
      id: 'hike-1',
      text: 'We meet at the gate at 5:15 and leave together.',
      sentAt: now.subtract(const Duration(days: 2)),
    ),
  ],
};
