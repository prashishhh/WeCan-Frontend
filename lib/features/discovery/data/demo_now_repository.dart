import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';

/// Sample WE CAN NOW for the demo. It shares its state with
/// [DemoDiscoveryRepository], so the home page shows the same session. Two
/// invented people ask to meet as soon as a session starts.
final class DemoNowRepository implements NowRepository {
  DemoNowRepository(this._discovery) : _openedAt = _discovery.clock();

  final DemoDiscoveryRepository _discovery;

  /// The sample sessions run out while the demo is open, as real ones do.
  final DateTime _openedAt;

  DemoParticipation get _state => _discovery.participation;

  static const _sessionId = 'own';

  /// The backend's fifteen categories.
  static const _categories = [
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

  static const _free = [
    ('riya', 'Riya', 'coffee-and-tea', 95, 'Up for a chat and a cold brew.'),
    ('kiran', 'Kiran', 'walking-and-running', 52, 'An easy loop, any pace.'),
    ('priya', 'Priya', 'studying', 20, ''),
    ('nima', 'Nima', 'board-games', 75, 'I have a chess set with me.'),
  ];

  static const _asking = [
    ('kiran', 'Kiran', 'Shall we take a walk by the river?'),
    ('nima', 'Nima', ''),
  ];

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refused(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  NowSession? get _open {
    final session = _state.nowSession;
    return session != null && session.isOpenAt(_discovery.clock())
        ? session
        : null;
  }

  @override
  Future<OwnNow> own() async {
    await _wait();
    return OwnNow(
      area: DemoDiscoveryRepository.homeArea,
      session: _open,
      choices: _state.nowChoices ?? const NowChoices(),
    );
  }

  @override
  Future<List<Choice>> categories() async => _categories;

  @override
  Future<void> start(NowChoices choices) async {
    await _wait();
    if (_discovery.isNewcomer) throw _refused('profile_incomplete');
    if (_open != null) throw _refused('now_already_active');
    _state
      ..nowChoices = choices
      ..waiting.addAll([for (final (id, _, _) in _asking) id]);
    _show(
      NowStatus.active,
      endsAt: _discovery.clock().add(Duration(minutes: choices.minutes)),
    );
  }

  void _show(NowStatus status, {required DateTime endsAt, String? meeting}) {
    final code = _state.nowChoices?.category;
    _state
      ..meeting = meeting
      ..ownSession = NowSession(
        id: _sessionId,
        status: status,
        endsAt: endsAt,
        category: _categories
            .where((one) => one.code == code)
            .firstOrNull
            ?.name,
        matchedName: _asking.where((one) => one.$1 == meeting).firstOrNull?.$2,
        matchedPhoto: meeting == null ? null : _discovery.photo(meeting).small,
      );
  }

  Future<NowSession> _change() async {
    await _wait();
    return _open ?? (throw _refused('now_ended'));
  }

  @override
  Future<void> pause(String sessionId) async {
    final session = await _change();
    _show(NowStatus.paused, endsAt: session.endsAt);
  }

  @override
  Future<void> resume(String sessionId) async {
    final session = await _change();
    _show(NowStatus.active, endsAt: session.endsAt);
  }

  @override
  Future<void> end(String sessionId) async {
    await _wait();
    _state.ownSession = null;
  }

  @override
  Future<ListPage<FreePerson>> freePeople({String? cursor}) async {
    await _wait();
    if (_discovery.isNewcomer) throw _refused('profile_incomplete');
    final now = _discovery.clock();
    final people = [
      for (final (id, name, category, minutes, note) in _free)
        FreePerson(
          sessionId: id,
          userId: id,
          name: name,
          photo: _discovery.photo(id),
          category: _categories.firstWhere((one) => one.code == category),
          area: DemoDiscoveryRepository.homeArea,
          note: note,
          endsAt: _openedAt.add(Duration(minutes: minutes)),
          isInvited: _state.invited.contains(id),
        ),
    ];
    return ListPage([
      for (final person in people)
        if (person.isOpenAt(now) && !_state.blocked.contains(person.userId))
          person,
    ]);
  }

  @override
  Future<void> invite(String sessionId) async {
    await _wait();
    if (!_state.invited.add(sessionId)) throw _refused('already_invited');
  }

  @override
  Future<ListPage<NowInvitation>> invitations({String? cursor}) async {
    await _wait();
    final session = _open;
    if (session == null) return const ListPage([]);
    return ListPage([
      for (final (id, name, note) in _asking)
        if (_state.waiting.contains(id) && !_state.blocked.contains(id))
          NowInvitation(
            id: id,
            userId: id,
            name: name,
            photo: _discovery.photo(id),
            note: note,
            endsAt: session.endsAt,
          ),
    ]);
  }

  @override
  Future<void> accept(String invitationId) async {
    final session = await _change();
    if (session.status == NowStatus.paused) throw _refused('now_paused');
    if (session.status == NowStatus.matched) throw _refused('now_matched');
    _state.waiting.remove(invitationId);
    _show(NowStatus.matched, endsAt: session.endsAt, meeting: invitationId);
  }

  @override
  Future<void> decline(String invitationId) async {
    await _change();
    _state.waiting.remove(invitationId);
  }
}
