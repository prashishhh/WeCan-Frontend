import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// A page with one long list: a back button, a title, and rows that are
/// built only when they come near the screen. The next page loads before the
/// person reaches the end.
///
/// A page whose rows are large already passes a [header] instead of a
/// [title].
class PagedListPage<T> extends StatefulWidget {
  const PagedListPage({
    required this.emptyText,
    required this.list,
    required this.itemBuilder,
    required this.onBack,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onFinishProfile,
    this.scrollController,
    this.title,
    this.header,
    this.bottomBar,
    this.problem,
    this.arrange,
    this.subtitle,
    this.filters,
    this.lead,
    this.footer,
    super.key,
  }) : assert(
         (title == null) != (header == null),
         'A list needs a title or a header, and not both.',
       );

  /// For a page that scrolls its list by itself.
  final ScrollController? scrollController;
  final String? title;

  /// Stays at the top in the place of the back button and [title]. It has
  /// a way back of its own.
  final Widget? header;

  /// Floats over the lower edge. The list ends above it.
  final Widget? bottomBar;

  /// Says why the list did not load. Null for the usual [LoadProblem].
  final Widget Function(Object? error)? problem;

  /// Stands under the title, such as the area the list is about.
  final Widget? subtitle;

  /// What the list can be narrowed to. It goes from edge to edge and stays
  /// while another list loads.
  final Widget? filters;

  /// Said when nothing fits. The app never fills the gap with samples. Null
  /// when [lead] says enough.
  final String? emptyText;

  /// Comes before the first item, once the list has loaded.
  final Widget? lead;

  /// Comes after the last item, such as where the list is from. It shows as
  /// soon as there are items, not only at the end of all pages.
  final Widget? footer;
  final AsyncValue<PagedItems<T>> list;

  /// Leaves out loaded items that do not belong here any more, or puts them
  /// in another order. Null shows everything as it came.
  final List<T> Function(List<T> items)? arrange;

  /// Builds one item. It also gets the one shown before it, so a list can
  /// put a title above each new group.
  final Widget Function(BuildContext context, T item, T? before) itemBuilder;

  /// Null when the list is a tab of its own.
  final VoidCallback? onBack;
  final Future<void> Function() onRefresh;
  final void Function({bool again}) onLoadMore;
  final VoidCallback onFinishProfile;

  @override
  State<PagedListPage<T>> createState() => _PagedListPageState<T>();
}

class _PagedListPageState<T> extends State<PagedListPage<T>> {
  /// How far from the end the next page is asked for: about one screen.
  static const _ahead = 800.0;
  static const _maxTitleScale = 1.2;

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
  void didUpdateWidget(PagedListPage<T> old) {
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
    final strings = AppLocalizations.of(context);
    final loaded = _loaded;
    final header = widget.header;
    final onBack = header == null ? widget.onBack : null;
    return Scaffold(
      // The list runs behind the bar and ends above it.
      extendBody: true,
      bottomNavigationBar: widget.bottomBar,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ?header,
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
            Expanded(child: _page(context, loaded)),
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context, PagedItems<T>? loaded) {
    final strings = AppLocalizations.of(context);
    final title = widget.title;
    final subtitle = widget.subtitle;
    final filters = widget.filters;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          _loadAhead(scroll.metrics);
          return false;
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.small)),
            if (title != null)
              _inset(
                Semantics(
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
            if (subtitle != null) _inset(subtitle),
            if (filters != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.small,
                  ),
                  child: filters,
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: title != null && subtitle == null && filters == null
                    ? AppSpacing.mediumLarge
                    : AppSpacing.small,
              ),
            ),
            if (loaded != null)
              ..._items(context, loaded)
            else
              SliverFillRemaining(
                hasScrollBody: false,
                child: widget.list.hasError && !widget.list.isLoading
                    ? widget.problem?.call(widget.list.error) ??
                          LoadProblem(
                            error: widget.list.error,
                            onRetry: widget.onRefresh,
                            onFinishProfile: widget.onFinishProfile,
                          )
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

  List<Widget> _items(BuildContext context, PagedItems<T> loaded) {
    final items = widget.arrange?.call(loaded.items) ?? loaded.items;
    final emptyText = widget.emptyText;
    final lead = widget.lead;
    final footer = widget.footer;
    return [
      if (lead != null) _inset(lead),
      if (emptyText != null && items.isEmpty && loaded.nextCursor == null)
        _inset(
          Text(
            emptyText,
            style: AppTypography.body.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
        ),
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
