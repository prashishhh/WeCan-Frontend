import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// Connection requests, and the people the person is connected with.
///
/// Failures are thrown as `AppException`. A request that was answered, taken
/// back or ran out meanwhile is refused with `request_closed`.
abstract interface class ConnectionRepository {
  /// Asks [userId] to connect, with up to
  /// [ConnectionRequest.longestIntroduction] characters or none. Returns the
  /// id of the request.
  Future<String> send(String userId, {String? introduction});

  Future<ListPage<ConnectionRequest>> requests(
    RequestDirection direction, {
    String? cursor,
  });

  /// Connects the two. Returns the id of their chat.
  Future<String> accept(String requestId);

  /// Cannot be undone. The sender is not told.
  Future<void> decline(String requestId);

  /// Takes the person's own request back.
  Future<void> cancel(String requestId);

  /// Newest first.
  Future<ListPage<Connection>> connections({String? cursor});

  /// Ends a connection and closes its chat. The other person is not told.
  Future<void> remove(String connectionId);
}
