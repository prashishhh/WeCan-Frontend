import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/notifications/notification_words.dart';
import 'package:we_can/features/discovery/presentation/notifications/notifications_controller.dart';
import 'package:we_can/features/discovery/presentation/notifications/widgets/notification_row.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';

/// What happened while the person was away, the newest first. Opening one
/// marks it as read.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  /// Whether the number on the bell of the home page is out of date.
  var _hasRead = false;

  NotificationsController get _controller =>
      ref.read(notificationsProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final now = ref.watch(currentTimeProvider);
    ref.listen(notificationsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final list = ref.watch(notificationsProvider);
    final hasUnread = list.value?.items.any((one) => !one.isRead) ?? false;
    return PopScope(
      // The bell is counted again once, on the way back.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _hasRead) ref.invalidate(homeControllerProvider);
      },
      child: PagedListPage<AppNotification>(
        title: strings.notificationsTitle,
        subtitle: hasUnread ? _ReadAll(onTap: _markAllRead) : null,
        emptyText: strings.notificationsEmpty,
        list: list,
        itemBuilder: (context, item, before) {
          final group = _group(item, text);
          final isFirst = before == null || _group(before, text) != group;
          return Column(
            key: ValueKey(item.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFirst)
                Padding(
                  padding: EdgeInsets.only(
                    top: before == null ? 0 : AppSpacing.medium,
                    bottom: AppSpacing.small,
                  ),
                  child: _GroupTitle(switch (group) {
                    _Group.today => strings.dayToday,
                    _Group.yesterday => strings.dayYesterday,
                    _Group.earlier => strings.notificationsEarlier,
                  }),
                ),
              NotificationRow(
                notification: item,
                when: text.ago(item.createdAt, now: now),
                onTap: () => _open(item),
              ),
            ],
          );
        },
        onBack: widget.onBack,
        onRefresh: _refresh,
        onLoadMore: ({again = false}) => _controller.loadMore(again: again),
        onFinishProfile: () => widget.onOpen(const FinishProfileDestination()),
      ),
    );
  }

  static _Group _group(AppNotification one, DiscoveryText text) =>
      switch (NepalTime.dayOf(one.createdAt).difference(text.today).inDays) {
        >= 0 => _Group.today,
        -1 => _Group.yesterday,
        _ => _Group.earlier,
      };

  void _open(AppNotification notification) {
    _hasRead |= !notification.isRead;
    _controller.markRead(notification);
    final destination = notification.destination;
    if (destination != null) widget.onOpen(destination);
  }

  Future<void> _markAllRead() async {
    _hasRead = true;
    final worked = await _controller.markAllRead();
    if (!worked) _say((strings) => strings.homeFailedTitle);
  }

  Future<void> _refresh() async {
    final hadList = ref.read(notificationsProvider).hasValue;
    final worked = await _controller.refresh();
    // Without a list the page itself says what went wrong.
    if (!worked && hadList) _say((strings) => strings.refreshFailed);
  }

  void _say(String Function(AppLocalizations strings) message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message(AppLocalizations.of(context)))),
    );
  }
}

enum _Group { today, yesterday, earlier }

class _ReadAll extends StatelessWidget {
  const _ReadAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Pressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            AppLocalizations.of(context).notificationsReadAll,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(Theme.of(context).colorScheme.primary),
          ),
        ),
      ),
    ),
  );
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label,
      style: AppTypography.title2
          .withWeight(FontWeight.w700)
          .style(Theme.of(context).colorScheme.onSurface),
    ),
  );
}
