import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';

/// Sample WE CAN NOW for the demo. It shares its state with
/// [DemoDiscoveryRepository], so the home page shows the same session. Two
/// invented people ask to meet as soon as a session starts, and Riya says
/// yes soon after she is asked.
final class DemoNowRepository implements NowRepository {
  DemoNowRepository(this._discovery) : _openedAt = _discovery.clock();

  final DemoDiscoveryRepository _discovery;

  /// The sample sessions run out while the demo is open, as real ones do.
  final DateTime _openedAt;

  DemoParticipation get _state => _discovery.participation;

  static const _sessionId = 'own';

  static const _free = [
    (
      person: 'riya',
      category: 'coffee-and-tea',
      minutes: 95,
      length: 120,
      note: 'Cold brew and a long chat?',
      intents: [NowIntent.friendship, NowIntent.socializing],
    ),
    (
      person: 'kiran',
      category: 'walking-and-running',
      minutes: 52,
      length: 60,
      note: 'An easy loop, any pace',
      intents: [NowIntent.fitness],
    ),
    (
      person: 'priya',
      category: 'studying',
      minutes: 20,
      length: 30,
      note: '',
      intents: [NowIntent.study],
    ),
    (
      person: 'nima',
      category: 'board-games',
      minutes: 75,
      length: 90,
      note: 'I have a chess set with me',
      intents: [NowIntent.activities, NowIntent.friendship],
    ),
  ];

  static const _asking = [
    (person: 'kiran', note: 'Shall we take a walk by the river?', ago: 4),
    (person: 'nima', note: '', ago: 9),
  ];

  /// Who accepts, and how long that takes.
  static const _saysYes = 'riya';
  static const _yesAfter = Duration(seconds: 15);

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refused(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  static const _gone = AppException(AppFailure.notFound, statusCode: 404);

  static Choice? _category(String? code) => DemoDiscoveryRepository.interests
      .where((one) => one.code == code)
      .firstOrNull;

  static NowPerson person(DemoDiscoveryRepository discovery, String id) =>
      NowPerson(
        userId: id,
        name: '${id[0].toUpperCase()}${id.substring(1)}',
        username: id,
        photo: discovery.photo(id),
      );

  NowContact _contact(String id) => contact(_state, id);

  /// A session names only a request that waits, not a connection.
  static NowContact contact(DemoParticipation state, String id) {
    final contact = state.contactWith(id);
    return (
      state: contact.state,
      requestId: contact.state == ContactState.connected
          ? null
          : contact.contactId,
    );
  }

  NowSession? get _open {
    final session = _state.nowSession;
    if (session == null || !session.isOpenAt(_discovery.clock())) return null;
    final match = session.match;
    if (match == null) return session;
    // The two may have connected in their chat meanwhile.
    return NowSession(
      id: session.id,
      status: session.status,
      details: session.details,
      waitingInvitations: session.waitingInvitations,
      match: _match(match.person.userId),
    );
  }

  /// The samples live on this phone, so nothing changes unseen.
  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<OwnNow> own() async {
    await _wait();
    return OwnNow(
      area: _discovery.ownArea,
      session: _open,
      choices:
          _state.nowChoices ??
          const NowChoices(
            intents: {NowIntent.friendship, NowIntent.socializing},
          ),
      invitationsLeft: OwnNow.mostInvitations - _state.invited.length,
    );
  }

  @override
  Future<List<Choice>> categories() async => DemoDiscoveryRepository.interests;

  @override
  Future<void> start(NowChoices choices) async {
    await _wait();
    _discovery.needProfile(visible: true);
    if (_open != null) throw _refused('now_already_active');
    _state
      ..nowChoices = choices
      ..waiting.addAll([for (final one in _asking) one.person]);
    _show(
      NowStatus.active,
      details: NowDetails(
        intents: choices.intents.toList(),
        category: _category(choices.category),
        note: choices.note,
        area: choices.area ?? _discovery.ownArea,
        audience: choices.audience,
        minutes: choices.minutes,
        endsAt: _discovery.clock().add(Duration(minutes: choices.minutes)),
      ),
    );
  }

  void _show(
    NowStatus status, {
    required NowDetails details,
    NowMatch? match,
  }) => _state.ownSession = NowSession(
    id: _sessionId,
    status: status,
    details: details,
    match: match,
  );

  Future<NowSession> _change() async {
    await _wait();
    return _open ?? (throw _refused('now_ended'));
  }

  @override
  Future<void> pause(String sessionId) async {
    final session = await _change();
    _show(NowStatus.paused, details: session.details);
  }

  @override
  Future<void> resume(String sessionId) async {
    final session = await _change();
    _show(NowStatus.active, details: session.details);
  }

  @override
  Future<void> extend(String sessionId, {required int minutes}) async {
    final session = await _change();
    final details = session.details;
    if (minutes < details.minutes) throw _refused('now_not_longer');
    _show(
      session.status,
      match: session.match,
      details: NowDetails(
        intents: details.intents,
        category: details.category,
        note: details.note,
        area: details.area,
        audience: details.audience,
        minutes: minutes,
        endsAt: details.endsAtWith(minutes),
      ),
    );
    if (session.match case final match?) {
      _state.openChat(
        match.conversationId,
        endsAt: details.endsAtWith(minutes),
      );
    }
  }

  @override
  Future<void> end(String sessionId) async {
    await _wait();
    if (_open?.match case final match?) {
      _state.openChat(match.conversationId, endsAt: _discovery.clock());
    }
    _state.ownSession = null;
  }

  List<FreePerson> get _freeNow {
    final now = _discovery.clock();
    return [
      for (final one in _free)
        if (!_state.blocked.contains(one.person))
          FreePerson(
            sessionId: one.person,
            person: person(_discovery, one.person),
            contact: _contact(one.person),
            details: NowDetails(
              intents: one.intents,
              category: _category(one.category),
              note: one.note,
              area: DemoDiscoveryRepository.homeArea,
              minutes: one.length,
              endsAt: _openedAt.add(Duration(minutes: one.minutes)),
            ),
            isInvited: _state.invited.containsKey(one.person),
          ),
    ].where((one) => one.isOpenAt(now)).toList();
  }

  bool _isAccepted(String id) {
    final invited = _state.invited[id];
    return id == _saysYes &&
        invited != null &&
        !_state.cancelled.contains(id) &&
        _discovery.clock().difference(invited.at) >= _yesAfter;
  }

  /// Opens the chat of a request that was accepted meanwhile.
  String? _chatOf(FreePerson free) {
    if (!_isAccepted(free.sessionId)) return null;
    _state.openChat(free.sessionId, endsAt: free.endsAt);
    return free.sessionId;
  }

  @override
  Future<ListPage<FreePerson>> freePeople({String? cursor}) async {
    await _wait();
    _discovery.needProfile(visible: true);
    return ListPage([
      for (final one in _freeNow)
        // Whoever said yes is not seen by anybody else.
        if (!_isAccepted(one.sessionId)) one,
    ]);
  }

  @override
  Future<FreePerson> freePerson(String sessionId) async =>
      (await freePeople()).items
          .where((one) => one.sessionId == sessionId)
          .firstOrNull ??
      (throw _gone);

  @override
  Future<void> invite(String sessionId, {String note = ''}) async {
    await _wait();
    if (_state.invited.containsKey(sessionId)) {
      throw _refused('already_invited');
    }
    _state.invited[sessionId] = (note: note, at: _discovery.clock());
  }

  @override
  Future<ListPage<NowInvitation>> invitations(
    NowDirection direction, {
    String? cursor,
  }) async {
    await _wait();
    return ListPage(switch (direction) {
      NowDirection.received => _received,
      NowDirection.sent => _sent,
    });
  }

  List<NowInvitation> get _received {
    final session = _open;
    if (session == null) return const [];
    final match = session.match;
    return [
      for (final one in _asking)
        if (!_state.blocked.contains(one.person) &&
            (_state.waiting.contains(one.person) ||
                match?.invitationId == one.person))
          NowInvitation(
            id: one.person,
            direction: NowDirection.received,
            person: person(_discovery, one.person),
            contact: _contact(one.person),
            details: session.details,
            note: one.note,
            sentAt: _discovery.clock().subtract(Duration(minutes: one.ago)),
            isAccepted: match?.invitationId == one.person,
            conversationId: match?.conversationId,
          ),
    ];
  }

  List<NowInvitation> get _sent => [
    for (final one in _freeNow)
      if (_state.invited[one.sessionId] case final invited?)
        if (!_state.cancelled.contains(one.sessionId))
          NowInvitation(
            id: _sentId(one.sessionId),
            direction: NowDirection.sent,
            person: one.person,
            contact: one.contact,
            details: one.details,
            note: invited.note,
            sentAt: invited.at,
            isAccepted: _isAccepted(one.sessionId),
            conversationId: _chatOf(one),
          ),
  ];

  static String _sentId(String sessionId) => 'to-$sessionId';

  @override
  Future<NowInvitation> invitation(String invitationId) async {
    await _wait();
    return [
          ..._received,
          ..._sent,
        ].where((one) => one.id == invitationId).firstOrNull ??
        (throw _gone);
  }

  @override
  Future<void> accept(String invitationId) async {
    final session = await _change();
    if (session.status == NowStatus.paused) throw _refused('now_paused');
    if (session.status == NowStatus.matched) throw _refused('now_matched');
    _state
      ..waiting.remove(invitationId)
      ..openChat(invitationId, endsAt: session.endsAt);
    _show(
      NowStatus.matched,
      details: session.details,
      match: _match(invitationId),
    );
  }

  /// In the demo a request and a chat are named after their person.
  NowMatch _match(String userId) => NowMatch(
    invitationId: userId,
    person: person(_discovery, userId),
    contact: _contact(userId),
    conversationId: userId,
  );

  @override
  Future<void> decline(String invitationId) async {
    await _change();
    _state.waiting.remove(invitationId);
  }

  @override
  Future<void> cancel(String invitationId) async {
    await _wait();
    for (final id in _state.invited.keys) {
      if (_sentId(id) == invitationId) _state.cancelled.add(id);
    }
  }
}
