import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// Reads the person's notifications and marks them as read.
///
/// Failures are thrown as `AppException`. Marking twice changes nothing.
abstract interface class NotificationRepository {
  /// One page, the newest first. The backend keeps them for 90 days.
  Future<ListPage<AppNotification>> notifications({String? cursor});

  Future<void> markRead(String id);

  /// Marks everything up to [newest] as read. What arrived after it stays
  /// unread. The moment comes from the backend, never from the phone's
  /// clock: `newest.createdAtText` is sent as it is.
  Future<void> markAllRead({required AppNotification newest});
}
