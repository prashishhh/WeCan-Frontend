import 'package:flutter_riverpod/misc.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

import 'fake_discovery_repository.dart';
import 'fake_item_repository.dart';
import 'fake_people_repository.dart';
import 'page_harness.dart';

const peopleArea = Area(
  code: 'bharatpur',
  name: 'Bharatpur',
  district: 'Chitwan',
);

/// Somebody whose id is their name in small letters.
Person samplePerson(
  String name, {
  int? age = 24,
  bool sameArea = true,
  List<String> shared = const ['Trekking', 'Cooking'],
  List<NowIntent> intents = const [NowIntent.friendship],
  ContactState contact = ContactState.none,
  String? contactId,
}) => Person(
  id: name.toLowerCase(),
  displayName: name,
  username: name.toLowerCase(),
  age: age,
  area: peopleArea,
  sameArea: sameArea,
  sharedInterests: shared,
  intents: intents,
  contact: contact,
  contactId: contactId,
);

final _photo = PhotoLinks(
  small: 'assets/demo/cafe.jpg',
  large: 'assets/demo/cafe.jpg',
  expiresAt: harnessNow.add(const Duration(hours: 1)),
);

PersonProfile sampleProfile(
  Person person, {
  String bio = 'New in town.',
  int photos = 2,
  ReceivedRequest? request,
}) => PersonProfile(
  person: person,
  bio: bio,
  interests: [...person.sharedInterests, 'Chess'],
  languages: const ['Nepali', 'English'],
  photos: [
    for (var index = 1; index <= photos; index++)
      (id: 'photo-$index', links: _photo),
  ],
  request: request,
);

PlanPerson _other(String name, {bool isHidden = false}) => PlanPerson(
  userId: name.toLowerCase(),
  name: name,
  username: isHidden ? null : name.toLowerCase(),
);

/// A request that was sent [ago] before the time of the tests.
ConnectionRequest sampleRequest(
  String name, {
  String? note,
  Duration ago = Duration.zero,
}) => ConnectionRequest(
  id: 'r-${name.toLowerCase()}',
  person: _other(name),
  introduction: note,
  sentAt: harnessNow.subtract(ago),
  expiresAt: harnessNow.subtract(ago).add(ConnectionRequest.waits),
);

Connection sampleConnection(
  String name, {
  int days = 0,
  bool isHidden = false,
}) => Connection(
  id: 'c-${name.toLowerCase()}',
  person: _other(name, isHidden: isHidden),
  conversationId: 'chat-${name.toLowerCase()}',
  since: harnessNow.subtract(Duration(days: days)),
);

/// Everything a page of People asks, answered by the fakes.
List<Override> peopleOverrides({
  required FakePeopleRepository people,
  required FakeConnectionRepository connections,
  required FakeItemRepository items,
  FakePeopleViewStore? store,
}) => [
  discoveryRepositoryProvider.overrideWithValue(
    FakeDiscoveryRepository(const DiscoveryHome(area: peopleArea)),
  ),
  peopleRepositoryProvider.overrideWithValue(people),
  connectionRepositoryProvider.overrideWithValue(connections),
  safetyRepositoryProvider.overrideWithValue(items),
  peopleViewStoreProvider.overrideWithValue(store),
];
