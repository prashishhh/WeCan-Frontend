import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

import 'page_harness.dart';

const sampleArea = Area(
  code: 'bharatpur',
  name: 'Bharatpur',
  district: 'Chitwan',
);
const walk = ItemRef(ItemType.activity, 'walk');
const mic = ItemRef(ItemType.event, 'mic');

final samplePhoto = PhotoLinks(
  small: 'assets/demo/cafe.jpg',
  large: 'assets/demo/cafe.jpg',
  expiresAt: harnessNow.add(const Duration(hours: 1)),
);

/// An activity six hours from now that Asha hosts, with two seats left.
ActivityDetails activityWith({
  PlanRole? role,
  PlanStatus status = PlanStatus.published,
  JoiningRule joining = JoiningRule.open,
  int going = 4,
  int waiting = 0,
  bool canJoin = true,
  Duration startsIn = const Duration(hours: 6),
  String description = 'A slow hour.',
  String? meetingPlace,
  String? conversationId,
}) => ActivityDetails(
  item: Activity(
    id: walk.id,
    title: 'Market walk',
    startsAt: harnessNow.add(startsIn),
    hostName: 'Asha',
    capacity: 6,
    going: going,
  ),
  hostId: 'asha',
  area: sampleArea,
  description: description,
  endsAt: harnessNow.add(startsIn + const Duration(hours: 2)),
  joining: joining,
  status: status,
  canJoin: canJoin,
  hasMeetingPlace: true,
  role: role,
  meetingPlace: meetingPlace,
  conversationId: conversationId,
  waiting: waiting,
);

/// An event tomorrow that Priya organizes.
EventDetails eventWith({
  PlanRole? role,
  PlanStatus status = PlanStatus.published,
  int registered = 42,
  bool canRegister = true,
  Duration startsIn = const Duration(hours: 24),
  Duration closesBefore = Duration.zero,
  PhotoLinks? cover,
  NewCover? newCover,
  String? refusal,
  bool hasWaitingChange = false,
  Uri? onlineLink,
}) => EventDetails(
  item: Event(
    id: mic.id,
    title: 'Open mic night',
    startsAt: harnessNow.add(startsIn),
    cover: cover,
  ),
  category: const Choice(code: 'music', name: 'Music'),
  area: sampleArea,
  description: 'Songs and jokes.',
  endsAt: harnessNow.add(startsIn + const Duration(hours: 3)),
  organizerName: 'Priya',
  status: status,
  capacity: 60,
  registered: registered,
  canRegister: canRegister,
  registrationEndsAt: harnessNow.add(startsIn - closesBefore),
  newCover: newCover,
  refusal: refusal,
  hasWaitingChange: hasWaitingChange,
  role: role,
  venue: 'Riverside Café',
  isOnline: onlineLink != null,
  onlineLink: onlineLink,
);

PlanPerson personOf(String name, {bool isYou = false, bool isListed = true}) =>
    PlanPerson(
      userId: name.toLowerCase(),
      name: name,
      isYou: isYou,
      username: isListed ? '${name.toLowerCase()}.k' : null,
    );

PlanMember memberOf(PlanPerson person, MemberStatus status) => PlanMember(
  person: person,
  status: status,
  since: harnessNow.subtract(const Duration(minutes: 12)),
);
