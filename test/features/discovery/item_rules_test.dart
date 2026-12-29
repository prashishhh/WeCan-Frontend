import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_offer.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/opening_hours.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';

const _area = Area(code: 'bharatpur', name: 'Bharatpur', district: 'Chitwan');

void main() {
  final now = DateTime.utc(2026, 12, 27, 4);
  final later = now.add(const Duration(hours: 5));

  group('An activity offers', () {
    ItemOffer? offer({
      JoiningRule joining = JoiningRule.open,
      PlanRole? role,
      int going = 2,
      DateTime? startsAt,
      PlanStatus status = PlanStatus.published,
      bool canJoin = true,
    }) => ActivityDetails(
      item: Activity(
        id: 'a',
        title: 'Walk',
        startsAt: startsAt ?? later,
        hostName: 'Asha',
        capacity: 4,
        going: going,
      ),
      hostId: 'asha',
      endsAt: later.add(const Duration(hours: 2)),
      canJoin: canJoin,
      area: _area,
      description: '',
      joining: joining,
      status: status,
      hasMeetingPlace: false,
      role: role,
    ).offer(now);

    test('what its host decided', () {
      expect(offer(), ItemOffer.join);
      expect(offer(joining: JoiningRule.approval), ItemOffer.askToJoin);
      expect(
        offer(joining: JoiningRule.approval, role: PlanRole.invited),
        ItemOffer.answerInvitation,
      );
      expect(offer(canJoin: false), ItemOffer.notOpen);
    });

    test('nothing when it is full, started or cancelled', () {
      expect(offer(going: 4), ItemOffer.full);
      expect(offer(startsAt: now), ItemOffer.started);
      expect(offer(status: PlanStatus.cancelled), ItemOffer.cancelled);
      expect(offer(status: PlanStatus.completed), ItemOffer.over);
    });

    test('what the person already did, also when it is full', () {
      expect(
        offer(going: 4, role: PlanRole.accepted),
        ItemOffer.joinedActivity,
      );
      expect(offer(role: PlanRole.pending), ItemOffer.requestSent);
      expect(offer(role: PlanRole.host), isNull);
    });
  });

  test('an event closes registration at its own time', () {
    ItemOffer? offer({DateTime? endsAt, PlanRole? role, int registered = 2}) =>
        EventDetails(
          item: Event(id: 'e', title: 'Hike', startsAt: later),
          area: _area,
          description: '',
          organizerName: 'Kiran',
          status: PlanStatus.published,
          category: const Choice(code: 'music', name: 'Music'),
          endsAt: later.add(const Duration(hours: 2)),
          capacity: 4,
          registered: registered,
          isOnline: false,
          registrationEndsAt: endsAt ?? later,
          role: role,
        ).offer(now);

    expect(offer(), ItemOffer.register);
    expect(offer(endsAt: now), ItemOffer.registrationClosed);
    expect(offer(registered: 4), ItemOffer.full);
    expect(offer(endsAt: now, role: PlanRole.registered), ItemOffer.registered);
    expect(offer(role: PlanRole.organizer), isNull);
  });

  test('a community without an owner takes nobody in', () {
    ItemOffer? offer({
      bool isActive = true,
      MembershipStatus? membership,
      JoiningRule joining = JoiningRule.open,
    }) => CommunityDetails(
      item: const Community(
        id: 'c',
        name: 'Bakers',
        category: Choice(code: 'food', name: 'Food'),
        members: 3,
      ),
      description: '',
      rules: '',
      joining: joining,
      status: isActive ? CommunityStatus.active : CommunityStatus.readOnly,
      membership: membership,
    ).offer(now);

    expect(offer(), ItemOffer.join);
    expect(offer(joining: JoiningRule.approval), ItemOffer.askToJoin);
    expect(offer(isActive: false), ItemOffer.closed);
    expect(
      offer(isActive: false, membership: MembershipStatus.accepted),
      ItemOffer.joinedCommunity,
    );
  });

  test('an opportunity can be applied to once', () {
    ItemOffer? offer({ApplicationStatus? application, bool isOpen = true}) =>
        OpportunityDetails(
          item: const Opportunity(
            id: 'o',
            title: 'Reading club',
            category: Choice(code: 'volunteering', name: 'Volunteering'),
            publisherName: 'Priya',
          ),
          description: '',
          skills: const [],
          workArrangement: WorkArrangement.remote,
          isOpen: isOpen,
          isOwn: false,
          application: application,
        ).offer(now);

    expect(offer(), ItemOffer.apply);
    expect(offer(isOpen: false), ItemOffer.closed);
    expect(
      offer(application: ApplicationStatus.pending),
      ItemOffer.applicationSent,
    );
    expect(
      offer(application: ApplicationStatus.accepted)?.canBeTakenBack,
      isFalse,
    );
    expect(offer(application: ApplicationStatus.declined)?.isOver, isTrue);
  });

  test('people cannot be saved, everything else can', () {
    for (final type in ItemType.values) {
      expect(ItemRef(type, 'x').canBeSaved, type != ItemType.person);
    }
  });

  test('a report offers the reasons the backend accepts', () {
    expect(ReportReason.of(ItemType.place).map((one) => one.code), [
      'incorrect_place_data',
      'scam',
      'unsafe_activity',
      'objectionable_content',
    ]);
    final others = ReportReason.of(ItemType.person);
    expect(others, hasLength(9));
    expect(others, isNot(contains(ReportReason.incorrectPlaceData)));
    expect(others.where((one) => one.isCritical).map((one) => one.code), [
      'self_harm',
      'child_abuse',
      'threat',
    ]);
  });

  group('Opening hours', () {
    test('reads days and times', () {
      final rules = parseOpeningHours(
        'Mo-Fr 09:00-12:00,13:00-17:00; Sa,Su 10:00-14:00; We off',
      )!;
      expect(rules[0].days, [(1, 5)]);
      expect(rules[0].times, [(540, 720), (780, 1020)]);
      expect(rules[1].days, [(6, 6), (7, 7)]);
      expect(rules[2].times, isEmpty);
      expect(parseOpeningHours('08:00-20:00')!.single.isEveryDay, isTrue);
      expect(parseOpeningHours('24/7')!.single.isAllDay, isTrue);
    });

    test('leaves anything else as it is', () {
      for (final text in [
        '',
        'Apr-Oct Mo-Su 08:00-18:00',
        'Mo-Fr sunrise-sunset',
        'PH off',
        'Mo 9-17',
        'Mo 09:75-17:00',
        'Mo 25:00-26:00',
        'by appointment',
      ]) {
        expect(parseOpeningHours(text), isNull, reason: text);
      }
    });
  });
}
