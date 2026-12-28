import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// A page with one long list: a back button, a title, and rows that are
/// built only when they come near the screen. The next page loads before the
/// person reaches the end.
class PagedListPage<T> extends StatelessWidget {
  const PagedListPage({
    required this.title,
    required this.emptyText,
    required this.list,
    required this.itemBuilder,
    required this.onBack,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onFinishProfile,
    this.isShown,
    this.subtitle,
    this.lead,
    this.footer,
    super.key,
  });

  final String title;

  /// Stands under the title, such as the area the list is about.
  final Widget? subtitle;

  /// Said when nothing fits. The app never fills the gap with samples. Null
  /// when [lead] says enough.
  final String? emptyText;

  /// Comes before the first item, once the list has loaded.
  final Widget? lead;

  /// Comes after the last item, such as where the list is from. It shows as
  /// soon as there are items, not only at the end of all pages.
  final Widget? footer;
  final AsyncValue<PagedItems<T>> list;

  /// Leaves out loaded items that do not belong here any more. Null shows
  /// everything.
  final bool Function(T item)? isShown;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Null when the list is a tab of its own.
  final VoidCallback? onBack;
  final Future<void> Function() onRefresh;
  final void Function({bool again}) onLoadMore;
  final VoidCallback onFinishProfile;

  /// How far from the end the next page is asked for: about one screen.
  static const _ahead = 800.0;
  static const _maxTitleScale = 1.3;

  bool _onScroll(ScrollMetrics metrics) {
    final loaded = list.isReloading ? null : list.value;
    if (loaded != null &&
        loaded.nextCursor != null &&
        !loaded.isLoadingMore &&
        !loaded.moreFailed &&
        metrics.axis == Axis.vertical &&
        metrics.extentAfter < _ahead) {
      onLoadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // Another area is another list, so the old one does not linger.
    final loaded = list.isReloading ? null : list.value;
    final onBack = this.onBack;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onBack != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: RoundIconButton(
                  icon: AppIcons.back,
                  label: strings.backLabel,
                  onTap: onBack,
                ),
              ),
            Expanded(
              child: loaded != null
                  ? _list(context, loaded)
                  : list.hasError && !list.isLoading
                  ? _problem(strings, list.error)
                  : Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: strings.homeLoading,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, PagedItems<T> loaded) {
    final secondary = AppPanelColors.of(context).secondary;
    final isShown = this.isShown;
    final items = isShown == null
        ? loaded.items
        : loaded.items.where(isShown).toList();
    final subtitle = this.subtitle;
    final emptyText = this.emptyText;
    final lead = this.lead;
    final footer = this.footer;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollMetricsNotification>(
        // Also when the first page is shorter than the screen.
        onNotification: (change) => _onScroll(change.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (scroll) => _onScroll(scroll.metrics),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenEdge,
                  AppSpacing.small,
                  AppSpacing.screenEdge,
                  AppSpacing.small,
                ),
                sliver: SliverToBoxAdapter(
                  child: Semantics(
                    header: true,
                    // A one-word title would otherwise break in the middle.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: _maxTitleScale,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ),
                  ),
                ),
              ),
              if (subtitle != null) _inset(subtitle),
              if (lead != null) _inset(lead),
              if (emptyText != null &&
                  items.isEmpty &&
                  loaded.nextCursor == null)
                _inset(
                  Text(emptyText, style: AppTypography.body.style(secondary)),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenEdge,
                ),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      itemBuilder(context, items[index]),
                ),
              ),
              if (footer != null && items.isNotEmpty) _inset(footer),
              SliverToBoxAdapter(
                child: _ListEnd(
                  isLoading: loaded.isLoadingMore,
                  hasFailed: loaded.moreFailed,
                  onRetry: () => onLoadMore(again: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _inset(Widget child) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    sliver: SliverToBoxAdapter(child: child),
  );

  Widget _problem(AppLocalizations strings, Object? error) {
    final needsProfile =
        error is AppException &&
        ActionRefusal.of(error) == ActionRefusal.profileIncomplete;
    if (needsProfile) {
      return MessageView(
        icon: AppIcons.person,
        title: strings.needsProfileTitle,
        message: strings.needsProfileBody,
        actionLabel: strings.needsProfileAction,
        onAction: onFinishProfile,
      );
    }
    final failure = error is AppException
        ? error.failure
        : AppFailure.unexpected;
    final isOffline =
        failure == AppFailure.networkUnavailable ||
        failure == AppFailure.timeout;
    return MessageView(
      icon: isOffline ? AppIcons.offline : AppIcons.problem,
      title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
      message: isOffline ? strings.offlineBody : strings.homeFailedBody,
      actionLabel: strings.tryAgain,
      onAction: onRefresh,
    );
  }
}

/// Room for the home bar of the phone, and how the next page is doing.
class _ListEnd extends StatelessWidget {
  const _ListEnd({
    required this.isLoading,
    required this.hasFailed,
    required this.onRetry,
  });

  final bool isLoading;
  final bool hasFailed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.medium,
        bottom: AppSpacing.large + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        child: hasFailed
            ? WeCanButton(
                label: strings.tryAgain,
                kind: WeCanButtonKind.text,
                onPressed: onRetry,
              )
            : isLoading
            ? CircularProgressIndicator(semanticsLabel: strings.homeLoading)
            : const SizedBox.shrink(),
      ),
    );
  }
}
