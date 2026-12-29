import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';

/// Sample sessions, people and requests for the tests of WE CAN NOW.
const nowArea = Area(code: 'bharatpur', name: 'Bharatpur', district: 'Chitwan');

NowDetails nowDetails({
  required DateTime endsAt,
  int minutes = 60,
  String note = '',
  Choice? category = const Choice(code: 'food', name: 'Food'),
  List<NowIntent> intents = const [NowIntent.friendship],
}) => NowDetails(
  area: nowArea,
  minutes: minutes,
  endsAt: endsAt,
  note: note,
  category: category,
  intents: intents,
);

NowPerson nowPerson(String name) =>
    NowPerson(userId: 'u-$name', name: name, username: name.toLowerCase());

const NowContact stranger = (state: ContactState.none, requestId: null);

/// The person's own session, called "own". With [meeting] it is matched.
NowSession nowSession({
  required DateTime endsAt,
  NowStatus status = NowStatus.active,
  int minutes = 60,
  int waiting = 0,
  String? meeting,
  Choice? category = const Choice(code: 'food', name: 'Food'),
}) => NowSession(
  id: 'own',
  status: meeting == null ? status : NowStatus.matched,
  details: nowDetails(endsAt: endsAt, minutes: minutes, category: category),
  waitingInvitations: waiting,
  match: meeting == null
      ? null
      : NowMatch(
          invitationId: 'i-$meeting',
          person: nowPerson(meeting),
          contact: stranger,
          conversationId: 'c1',
        ),
);

FreePerson freePerson(
  String name, {
  required DateTime endsAt,
  String? note,
  NowContact contact = stranger,
}) => FreePerson(
  sessionId: 's-$name',
  person: nowPerson(name),
  contact: contact,
  details: nowDetails(
    endsAt: endsAt,
    minutes: 120,
    note: note ?? 'Tea with $name',
  ),
);

/// A request whose id is "i-" and the name.
NowInvitation nowRequest(
  String name, {
  required DateTime endsAt,
  NowDirection direction = NowDirection.received,
  bool isAccepted = false,
  String note = '',
}) => NowInvitation(
  id: 'i-$name',
  direction: direction,
  person: nowPerson(name),
  contact: stranger,
  details: nowDetails(endsAt: endsAt, note: 'Tea by the river?'),
  sentAt: endsAt.subtract(const Duration(hours: 1, minutes: 5)),
  isAccepted: isAccepted,
  conversationId: isAccepted ? 'c1' : null,
  note: note,
);

/// Stands in for an item page that a test does not open.
const unusedDetails = CommunityDetails(
  item: Community(
    id: 'nothing',
    name: '',
    category: Choice(code: 'food', name: 'Food'),
    members: 0,
  ),
  description: '',
  rules: '',
  joining: JoiningRule.open,
  isActive: true,
  isOwn: false,
);
