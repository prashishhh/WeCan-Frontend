import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_people.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/domain/people_repository.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';

/// Lets the demo look through [DemoPeople], with the backend's refusals.
/// Nothing leaves the phone. Asha would like to connect as well, so both
/// choosing "Connect" can be tried with them.
final class DemoPeopleRepository implements PeopleRepository {
  DemoPeopleRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  static const wouldConnect = 'asha';

  DemoParticipation get _state => _discovery.participation;

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  @override
  Future<bool> hasCards() async => true;

  List<Person> _fitting(PeopleFilter filter) {
    _discovery.needProfile();
    return [
      for (final person in DemoPeople(_discovery).all)
        if (DemoPeople.fits(person, filter)) person,
    ];
  }

  @override
  Future<ListPage<Person>> people(PeopleFilter filter, {String? cursor}) async {
    await _wait();
    return ListPage(_fitting(filter));
  }

  @override
  Future<List<Person>> cards(PeopleFilter filter) async {
    await _wait();
    return [
      for (final person in _fitting(filter))
        if (person.contact == ContactState.none &&
            !_state.choices.containsKey(person.id) &&
            !_state.parted.contains(person.id))
          person,
    ];
  }

  @override
  Future<PersonProfile> person(String userId) async {
    await _wait();
    return _profileOf((person) => person.id == userId);
  }

  @override
  Future<PersonProfile> byUsername(String username) async {
    await _wait();
    return _profileOf((person) => person.username == username.toLowerCase());
  }

  PersonProfile _profileOf(bool Function(Person person) isMeant) {
    final person = DemoPeople(_discovery).all.where(isMeant).firstOrNull;
    if (person == null) throw _gone;
    final request = _state.received[person.id];
    return PersonProfile(
      person: person,
      bio: DemoPeople.bioOf(person.id),
      interests: DemoPeople.interestsOf(person.id),
      languages: DemoPeople.languagesOf(person.id),
      photos: [
        for (final name in DemoPeople.picturesOf(person.id))
          (id: '${person.id}-$name', links: _discovery.photo(name)),
      ],
      request: person.contact == ContactState.requestReceived && request != null
          ? (introduction: request.introduction, expiresAt: request.expiresAt)
          : null,
    );
  }

  @override
  Future<NewConnection?> choose(String userId, PersonChoice choice) async {
    await _wait();
    final person = DemoPeople(_discovery).all
        .where((one) => one.id == userId)
        .firstOrNull;
    if (person == null) throw _gone;
    if (person.contact == ContactState.connected) {
      throw _refuse('already_connected');
    }
    if (choice == PersonChoice.connect) {
      if (person.contact != ContactState.none) {
        throw _refuse('request_already_waiting');
      }
      if (!_discovery.profile.isVisible) throw _refuse('profile_hidden');
      if (userId == wouldConnect) {
        _state.connect(userId, _discovery.clock());
        return (connectionId: userId, conversationId: userId);
      }
    }
    _state.choices[userId] = choice;
    return null;
  }

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  @override
  Future<void> undoChoice(String userId) async {
    await _wait();
    _state.choices.remove(userId);
  }
}
