import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile_choices.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';

/// The invented people of the demo, as they describe themselves. Which
/// interests are shared follows from the person's own profile, like on the
/// backend.
final class DemoPeople {
  const DemoPeople(this._discovery);

  final DemoDiscoveryRepository _discovery;

  /// The cards of everybody, whoever fits best first.
  List<Person> get all => [
    for (final MapEntry(key: id, value: one) in _samples.entries)
      if (!_discovery.participation.blocked.contains(id)) _card(id, one),
  ];

  static String bioOf(String id) => _samples[id]?.bio ?? '';

  static List<String> interestsOf(String id) =>
      _names(demoInterests, _samples[id]?.interests);

  static List<String> languagesOf(String id) =>
      _names(demoLanguages, _samples[id]?.languages);

  /// The pictures of [id], the main one first.
  static List<String> picturesOf(String id) => [id, ...?_samples[id]?.pictures];

  static List<String> _names(List<Choice> choices, Set<String>? codes) => [
    for (final choice in choices)
      if (codes?.contains(choice.code) ?? false) choice.name,
  ];

  /// Whether [person] fits [filter]. Like on the backend, somebody who
  /// hides their age fits no age.
  static bool fits(Person person, PeopleFilter filter) {
    final one = _samples[person.id]!;
    final age = person.age;
    final ages = filter.ages;
    return _any(filter.intents, one.intents) &&
        _any(filter.interests, one.interests) &&
        _any(filter.languages, one.languages) &&
        (filter.area == null || filter.area == person.area) &&
        (ages == null || age != null && age >= ages.from && age <= ages.to);
  }

  static bool _any<T>(Set<T> wanted, Set<T> has) =>
      wanted.isEmpty || wanted.any(has.contains);

  Person _card(String id, _Sample one) {
    final contact = _discovery.participation.contactWith(id);
    final own = _discovery.profile.answers.interests;
    return Person(
      id: id,
      displayName: '${id[0].toUpperCase()}${id.substring(1)}',
      username: id,
      age: one.age,
      area: one.area,
      sameArea: one.area == _discovery.ownArea,
      sharedInterests: _names(demoInterests, one.interests.intersection(own)),
      intents: one.intents.toList(),
      contact: contact.state,
      contactId: contact.contactId,
      photo: _discovery.photo(id),
    );
  }

  static const _samples = <String, _Sample>{
    'kiran': (
      age: 24,
      area: DemoDiscoveryRepository.homeArea,
      bio:
          'New in town, so every weekend is a small trip. I make good dal '
          'and I am always up for a long walk.',
      intents: {NowIntent.friendship, NowIntent.activities},
      interests: {'trekking', 'cooking', 'music', 'photography'},
      languages: {'nepali', 'english'},
      pictures: ['flags', 'cafe'],
    ),
    'bikash': (
      age: null,
      area: DemoDiscoveryRepository.homeArea,
      bio: 'Always up for a game after work, and for a slow ride on Sunday.',
      intents: {NowIntent.activities, NowIntent.fitness},
      interests: {'cycling', 'trekking', 'badminton'},
      languages: {'nepali', 'bhojpuri'},
      pictures: ['bike'],
    ),
    'asha': (
      age: 29,
      area: DemoDiscoveryRepository.homeArea,
      bio: 'Runs the craft morning on Wednesdays and feeds everybody after.',
      intents: {NowIntent.friendship, NowIntent.socializing},
      interests: {'cooking', 'art', 'gardening'},
      languages: {'nepali', 'english', 'tharu'},
      pictures: [],
    ),
    'priya': (
      age: 27,
      area: DemoDiscoveryRepository.kathmandu,
      bio: 'Plays at the open mic and is slowly learning a third language.',
      intents: {NowIntent.activities, NowIntent.study},
      interests: {'cycling', 'music', 'learning-languages'},
      languages: {'nepali', 'hindi', 'english'},
      pictures: ['place_cafe'],
    ),
    'nima': (
      age: 26,
      area: DemoDiscoveryRepository.kathmandu,
      bio: 'Grew up in the hills and still looks for them on every map.',
      intents: {NowIntent.exploration},
      interests: {'trekking', 'music', 'food'},
      languages: {'sherpa', 'nepali', 'english'},
      pictures: [],
    ),
    'riya': (
      age: 28,
      area: DemoDiscoveryRepository.homeArea,
      bio: 'Knows every café in town and reads in most of them.',
      intents: {NowIntent.friendship},
      interests: {'cooking', 'coffee-and-tea', 'reading'},
      languages: {'nepali', 'english'},
      pictures: ['cafe'],
    ),
    'suman': (
      age: 31,
      area: DemoDiscoveryRepository.pokhara,
      bio: 'New to the lake side and looking for a football team.',
      intents: {NowIntent.friendship, NowIntent.activities},
      interests: {'football', 'programming'},
      languages: {'nepali', 'english'},
      pictures: [],
    ),
  };
}

typedef _Sample = ({
  int? age,
  Area area,
  String bio,
  Set<NowIntent> intents,
  Set<String> interests,
  Set<String> languages,
  List<String> pictures,
});
