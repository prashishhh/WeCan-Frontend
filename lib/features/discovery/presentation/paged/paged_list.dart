import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// A long list whose rows are built only when they come near the screen. The
/// next page loads before the person reaches the end. Pulling down loads it
/// again.
class PagedList<T> extends StatefulWidget {
  const PagedList({
    required this.list,
    required this.itemBuilder,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onFinishProfile,
    this.scrollController,
    this.top = const [],
    this.sheetTop,
    this.loading,
    this.problem,
    this.arrange,
    this.empty,
    this.lead,
    this.footer,
    this.shows,
    super.key,
  });

  /// For a page that scrolls its list by itself.
  final ScrollController? scrollController;

  /// What scrolls away above the list. It stays while another list loads.
  final List<Widget> top;

  /// When given, the list lies on a sheet with round corners that slides
  /// over [top], and this stands at the head of it.
  final Widget? sheetTop;

  /// Stands in for the first rows. Null for a spinner.
  final Widget? loading;

  /// Says why the list did not load. Null for the usual [LoadProblem].
  final Widget Function(Object? error)? problem;

  /// Said when nothing fits. Null when [lead] says enough.
  final Widget? empty;

  /// Comes before the first item, once the list has loaded.
  final Widget? lead;

  /// Comes after the last item, such as where the list is from. It shows as
  /// soon as there are items, not only at the end of all pages.
  final Widget? footer;

  /// Names the list when a page switches between several. The rows of
  /// another one fade in. Null for a page with a single list.
  final Object? shows;
  final AsyncValue<PagedItems<T>> list;

  /// Leaves out loaded items that do not belong here any more, or puts them
  /// in another order. Null shows everything as it came.
  final List<T> Function(List<T> items)? arrange;

  /// Builds one item. It also gets the one shown before it, so a list can
  /// put a title above each new group.
  final Widget Function(BuildContext context, T item, T? before) itemBuilder;
  final Future<void> Function() onRefresh;
  final void Function({bool again}) onLoadMore;
  final VoidCallback onFinishProfile;

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  /// How far from the end the next page is asked for: about one screen.
  static const _ahead = 800.0;

  final _ownScroll = ScrollController();

  ScrollController get _scroll => widget.scrollController ?? _ownScroll;

  /// What is loaded. Another area is another list, so while it loads the
  /// old one does not linger.
  PagedItems<T>? get _loaded =>
      widget.list.isReloading ? null : widget.list.value;

  @override
  void initState() {
    super.initState();
    _checkSoon();
  }

  @override
  void didUpdateWidget(PagedList<T> old) {
    super.didUpdateWidget(old);
    if (old.list != widget.list) _checkSoon();
  }

  @override
  void dispose() {
    _ownScroll.dispose();
    super.dispose();
  }

  /// A page of items may not fill the screen. Nobody can scroll then, so
  /// the next page has to come without that.
  void _checkSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) _loadAhead(_scroll.position);
  });

  void _loadAhead(ScrollMetrics metrics) {
    final loaded = _loaded;
    if (loaded != null &&
        loaded.nextCursor != null &&
        !loaded.isLoadingMore &&
        !loaded.moreFailed &&
        metrics.axis == Axis.vertical &&
        metrics.extentAfter < _ahead) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    final sheetTop = widget.sheetTop;
    final rows = _faded(
      loaded != null ? _items(loaded) : [_nothingYet()],
      isLoaded: loaded != null,
    );
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          // A list that gets shorter scrolls while it is laid out, and
          // nothing may change before that is done.
          SchedulerBinding.instance.schedulerPhase ==
                  SchedulerPhase.persistentCallbacks
              ? _checkSoon()
              : _loadAhead(scroll.metrics);
          return false;
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...widget.top,
            if (sheetTop == null)
              ...rows
            else
              DecoratedSliver(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.extraLarge),
                  ),
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(child: sheetTop),
                    ...rows,
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _faded(List<Widget> slivers, {required bool isLoaded}) {
    final shows = widget.shows;
    if (shows == null) return slivers;
    return [
      for (final (index, sliver) in slivers.indexed)
        TweenAnimationBuilder<double>(
          key: ValueKey((shows, isLoaded, index)),
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.normal,
          curve: AppMotion.standard,
          builder: (context, opacity, sliver) =>
              SliverOpacity(opacity: opacity, sliver: sliver),
          child: sliver,
        ),
    ];
  }

  /// What stands here while there are no rows, or why they did not come.
  Widget _nothingYet() {
    final child = widget.list.hasError && !widget.list.isLoading
        ? widget.problem?.call(widget.list.error) ??
              LoadProblem(
                error: widget.list.error,
                onRetry: widget.onRefresh,
                onFinishProfile: widget.onFinishProfile,
              )
        : widget.loading ??
              Center(
                child: CircularProgressIndicator(
                  semanticsLabel: AppLocalizations.of(context).homeLoading,
                ),
              );
    return widget.sheetTop == null
        ? SliverFillRemaining(hasScrollBody: false, child: child)
        : _inset(child);
  }

  List<Widget> _items(PagedItems<T> loaded) {
    final items = widget.arrange?.call(loaded.items) ?? loaded.items;
    final empty = widget.empty;
    final lead = widget.lead;
    final footer = widget.footer;
    return [
      if (lead != null) _inset(lead),
      if (empty != null && items.isEmpty && loaded.nextCursor == null)
        _inset(empty),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        sliver: SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) => widget.itemBuilder(
            context,
            items[index],
            index == 0 ? null : items[index - 1],
          ),
        ),
      ),
      if (footer != null && items.isNotEmpty) _inset(footer),
      SliverToBoxAdapter(
        child: _ListEnd(
          isLoading: loaded.isLoadingMore,
          hasFailed: loaded.moreFailed,
          onRetry: () => widget.onLoadMore(again: true),
        ),
      ),
    ];
  }

  static Widget _inset(Widget child) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    sliver: SliverToBoxAdapter(child: child),
  );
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
