import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

void main() {
  final now = DateTime.utc(2026, 12, 28, 6);

  group('Nepal time', () {
    test('is 5 hours 45 minutes ahead and turns the day at midnight', () {
      expect(
        NepalTime.of(DateTime.utc(2026, 12, 27, 18, 14)),
        DateTime.utc(2026, 12, 27, 23, 59),
      );
      expect(
        NepalTime.dayOf(DateTime.utc(2026, 12, 27, 18, 15)),
        DateTime.utc(2026, 12, 28),
      );
    });

    test('goes back to the same moment', () {
      expect(
        NepalTime.of(NepalTime.at(2026, 12, 31, 5, 30)),
        DateTime.utc(2026, 12, 31, 5, 30),
      );
    });
  });

  group('upcoming plans', () {
    OwnPlan plan(
      String id, {
      int startsIn = 1,
      PlanRole role = PlanRole.accepted,
      bool isPublished = true,
    }) => OwnPlan(
      id: id,
      type: PlanType.activity,
      title: id,
      startsAt: now.add(Duration(hours: startsIn)),
      endsAt: now.add(Duration(hours: startsIn + 2)),
      isPublished: isPublished,
      role: role,
    );
    List<String> upcoming(List<OwnPlan> plans, {int limit = 9}) => [
      for (final plan in OwnPlan.upcoming(plans, now: now, limit: limit))
        plan.id,
    ];

    test('come soonest first, up to the limit', () {
      final plans = [plan('c', startsIn: 9), plan('a'), plan('b', startsIn: 5)];
      expect(upcoming(plans), ['a', 'b', 'c']);
      expect(upcoming(plans, limit: 2), ['a', 'b']);
    });

    test('include a running one and leave out one that is over', () {
      expect(
        upcoming([plan('running', startsIn: -1), plan('over', startsIn: -2)]),
        ['running'],
      );
    });

    test('are only what is certain', () {
      expect(
        upcoming([
          for (final role in PlanRole.values) plan(role.name, role: role),
          plan('draft', role: PlanRole.host, isPublished: false),
        ]),
        unorderedEquals(['host', 'accepted', 'organizer', 'registered']),
      );
    });
  });

  test('a session empties its ring over two hours', () {
    NowSession session(int minutes) => NowSession(
      id: 'own',
      status: NowStatus.active,
      endsAt: now.add(Duration(minutes: minutes)),
    );
    expect(session(120).ringAt(now), 1);
    expect(session(30).ringAt(now), 0.25);
    expect(session(180).ringAt(now), 1);
    expect(session(0).isOpenAt(now), isFalse);
    expect(session(-5).leftAt(now), Duration.zero);
  });

  test('an activity never has fewer than no seats', () {
    Activity activity(int going) => Activity(
      id: 'a',
      title: 'a',
      startsAt: now,
      hostName: 'Asha',
      capacity: 4,
      going: going,
    );
    expect(activity(3).seatsLeft, 1);
    expect(activity(5).seatsLeft, 0);
  });

  test('the page is good until its first picture link runs out', () {
    const area = Area(code: 'a', name: 'A', district: 'D');
    Place place(int? hours) => Place(
      id: '$hours',
      name: 'p',
      category: const Choice(code: 'park', name: 'Parks'),
      area: area,
      cover: hours == null
          ? null
          : PhotoLinks(
              small: 's',
              large: 'l',
              expiresAt: now.add(Duration(hours: hours)),
            ),
    );
    expect(const DiscoveryHome(area: area).photosExpireAt, isNull);
    expect(
      DiscoveryHome(
        area: area,
        places: [place(3), place(null), place(1)],
      ).photosExpireAt,
      now.add(const Duration(hours: 1)),
    );
  });
}
