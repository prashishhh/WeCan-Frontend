import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/now/free_people_controller.dart';
import 'package:we_can/features/discovery/presentation/now/met_plans.dart';
import 'package:we_can/features/discovery/presentation/now/requests_controller.dart';

/// What the WE CAN NOW page knows about the person themselves.
final class NowData {
  const NowData({
    required this.own,
    required this.categories,
    this.cancelledWith,
  });

  final OwnNow own;

  /// Empty when they could not be read. A category is optional, so the form
  /// then goes without.
  final List<Choice> categories;

  /// Who took back an accepted plan while the app was open. The session is
  /// hidden then, and this says why.
  final NowPerson? cancelledWith;
}

/// Supplies the person's own session, and changes it.
final nowControllerProvider =
    AsyncNotifierProvider.autoDispose<NowController, NowData>(
      NowController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class NowController extends AsyncNotifier<NowData> {
  NowRepository get _repository => ref.read(nowRepositoryProvider);

  /// Whom the person was meeting in which session, as last seen.
  ({String sessionId, NowPerson person})? _lastMeeting;

  @override
  Future<NowData> build() async {
    final changes = _repository.changes.listen((_) => _reloadAll());
    ref.onDispose(changes.cancel);
    final categories = _categories();
    final own = await _repository.own();
    final session = own.session;
    if (ref.mounted) ref.read(metPlansProvider.notifier).seeOwn(session);
    return NowData(
      own: own,
      categories: await categories,
      cancelledWith: _cancelledWith(session),
    );
  }

  NowPerson? _cancelledWith(NowSession? session) {
    final match = session?.match;
    if (session == null) {
      _lastMeeting = null;
    } else if (match != null) {
      _lastMeeting = (sessionId: session.id, person: match.person);
    } else if (session.status == NowStatus.paused &&
        _lastMeeting?.sessionId == session.id) {
      return _lastMeeting?.person;
    } else {
      _lastMeeting = null;
    }
    return null;
  }

  Future<List<Choice>> _categories() async {
    try {
      return await _repository.categories();
    } on AppException {
      return const [];
    }
  }

  void _reloadAll() {
    if (!ref.mounted) return;
    ref
      ..invalidate(requestsProvider)
      ..invalidate(requestProvider)
      ..invalidate(homeControllerProvider)
      ..invalidateSelf();
  }

  /// Forgets a meeting that the person ended themselves by blocking, so the
  /// page does not call it cancelled.
  void forgetMeeting() => _lastMeeting = null;

  Future<void> start(NowChoices choices) => _change(() async {
    await _repository.start(choices);
    // Who fits depends on what the person is looking for.
    if (ref.mounted) ref.invalidate(freePeopleControllerProvider);
  });

  Future<void> pause(String sessionId) =>
      _change(() => _repository.pause(sessionId));

  Future<void> resume(String sessionId) =>
      _change(() => _repository.resume(sessionId));

  Future<void> extend(String sessionId, {required int minutes}) =>
      _change(() => _repository.extend(sessionId, minutes: minutes));

  /// Ends the session. A meeting in it is over as well.
  Future<void> end(NowSession session) => _change(() async {
    await _repository.end(session.id);
    final match = session.match;
    if (match != null && ref.mounted) {
      ref.read(metPlansProvider.notifier).end(match.invitationId);
    }
  });

  Future<void> _change(Future<void> Function() send) async {
    await send();
    if (ref.mounted) await reload();
  }

  /// Loads the session, its requests and the home page behind it again.
  /// What is on screen stays there, also when this fails.
  Future<void> reload() async {
    _reloadAll();
    try {
      await future;
    } on AppException {
      // The page keeps what it had. The next press reports a failure.
    }
  }
}
