import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the person's notifications.
final notificationsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationsController,
      PagedItems<AppNotification>
    >(NotificationsController.new, retry: (_, _) => null);

class NotificationsController extends PagedController<AppNotification> {
  @override
  Future<ListPage<AppNotification>> load(String? cursor) =>
      ref.read(notificationRepositoryProvider).notifications(cursor: cursor);

  @override
  PhotoLinks? photoOf(AppNotification item) => item.actor?.photo;

  @override
  String idOf(AppNotification item) => item.id;

  /// Marks one as read at once. A failure is not worth a message: the
  /// person has seen it, and it only counts as unread a little longer.
  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    change(
      (items) => [
        for (final one in items) one.id == notification.id ? one.asRead() : one,
      ],
    );
    try {
      await ref.read(notificationRepositoryProvider).markRead(notification.id);
    } on AppException {
      // It is unread again the next time the list loads.
    }
  }

  /// Marks everything up to the newest one on the page as read, then loads
  /// the list and the number on the bell again. Returns whether it worked.
  Future<bool> markAllRead() async {
    final before = state.value?.items ?? const <AppNotification>[];
    if (before.isEmpty) return true;
    change((items) => [for (final one in items) one.asRead()]);
    var worked = true;
    try {
      await ref
          .read(notificationRepositoryProvider)
          .markAllRead(newest: before.first);
    } on AppException {
      worked = false;
    }
    if (ref.mounted) {
      ref
        ..invalidate(homeControllerProvider)
        ..invalidateSelf();
    }
    return worked;
  }
}
