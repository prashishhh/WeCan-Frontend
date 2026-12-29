import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_text_check.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/connection_repository.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// Keeps the connection requests of the demo, with the backend's refusals.
/// Nobody is told anything. A request, a connection and a chat all have the
/// id of the other person here.
final class DemoConnectionRepository implements ConnectionRepository {
  DemoConnectionRepository(this._discovery) : _groups = DemoGroups(_discovery);

  final DemoDiscoveryRepository _discovery;
  final DemoGroups _groups;

  DemoParticipation get _state => _discovery.participation;

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refuse(String code, {int status = 409}) =>
      AppException(AppFailure.validation, statusCode: status, code: code);

  @override
  Future<String> send(String userId, {String? introduction}) async {
    await _wait();
    final text = introduction?.trim() ?? '';
    if (text.length > ConnectionRequest.longestIntroduction) {
      throw _refuse('invalid_introduction', status: 400);
    }
    if (demoContactDetails.hasMatch(text)) {
      throw _refuse('contact_details_not_allowed', status: 400);
    }
    if (_state.blocked.contains(userId)) {
      throw const AppException(
        AppFailure.notFound,
        statusCode: 404,
        code: 'not_found',
      );
    }
    _discovery.needProfile(visible: true);
    switch (_state.contactWith(userId).state) {
      case ContactState.connected:
        throw _refuse('already_connected');
      case ContactState.requestSent || ContactState.requestReceived:
        throw _refuse('request_already_waiting');
      case ContactState.none:
        break;
    }
    _state.ask(
      userId,
      _discovery.clock(),
      introduction: text.isEmpty ? null : text,
    );
    return userId;
  }

  @override
  Future<ListPage<ConnectionRequest>> requests(
    RequestDirection direction, {
    String? cursor,
  }) async {
    await _wait();
    final waiting = switch (direction) {
      RequestDirection.received => _state.received,
      RequestDirection.sent => _state.requested,
    };
    return ListPage(
      [
        for (final MapEntry(key: id, value: request) in waiting.entries)
          if (!_state.blocked.contains(id))
            ConnectionRequest(
              id: id,
              person: _groups.person(id),
              introduction: request.introduction,
              sentAt: request.sentAt,
              expiresAt: request.expiresAt,
            ),
      ]..sort((a, b) => b.sentAt.compareTo(a.sentAt)),
    );
  }

  @override
  Future<String> accept(String requestId) async {
    await _wait();
    _discovery.needProfile(visible: true);
    if (!_state.received.containsKey(requestId)) {
      throw _refuse('request_closed');
    }
    _state.connect(requestId, _discovery.clock());
    return requestId;
  }

  @override
  Future<void> decline(String requestId) async {
    await _wait();
    if (_state.received.remove(requestId) == null) {
      throw _refuse('request_closed');
    }
    _state.parted.add(requestId);
  }

  @override
  Future<void> cancel(String requestId) async {
    await _wait();
    if (_state.requested.remove(requestId) == null) {
      throw _refuse('request_closed');
    }
  }

  @override
  Future<ListPage<Connection>> connections({String? cursor}) async {
    await _wait();
    return ListPage(
      [
        for (final MapEntry(key: id, value: since) in _state.connected.entries)
          if (!_state.blocked.contains(id))
            Connection(
              id: id,
              person: _groups.person(id),
              conversationId: id,
              since: since,
            ),
      ]..sort((a, b) => b.since.compareTo(a.since)),
    );
  }

  @override
  Future<void> remove(String connectionId) async {
    await _wait();
    _state.connected.remove(connectionId);
    _state.parted.add(connectionId);
  }
}
