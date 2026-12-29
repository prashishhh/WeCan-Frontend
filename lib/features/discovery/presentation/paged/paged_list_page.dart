import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';

/// A page with one long list: a back button, a title, and rows that are
/// built only when they come near the screen. The next page loads before the
/// person reaches the end.
///
/// A page can bring a [header] of its own, beside or instead of the
/// [title].
class PagedListPage<T> extends StatelessWidget {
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
    this.loading,
    this.problem,
    this.arrange,
    this.subtitle,
    this.filters,
    this.lead,
    this.footer,
    this.shows,
    super.key,
  }) : assert(
         title != null || header != null,
         'A list needs a title or a header.',
       );

  /// For a page that scrolls its list by itself.
  final ScrollController? scrollController;
  final String? title;

  /// Stays at the top in the place of the back button, and has a way back
  /// of its own.
  final Widget? header;

  /// Floats over the lower edge. The list ends above it.
  final Widget? bottomBar;

  /// Stands in for the first rows. Null for a spinner.
  final Widget? loading;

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

  /// Names the list when the page switches between several, see [PagedList].
  final Object? shows;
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

  static const _maxTitleScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final onBack = header == null ? this.onBack : null;
    final emptyText = this.emptyText;
    return Scaffold(
      // The list runs behind the bar and ends above it.
      extendBody: true,
      bottomNavigationBar: bottomBar,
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
                  label: AppLocalizations.of(context).backLabel,
                  onTap: onBack,
                ),
              ),
            Expanded(
              child: PagedList<T>(
                scrollController: scrollController,
                top: _top(context),
                list: list,
                itemBuilder: itemBuilder,
                arrange: arrange,
                loading: loading,
                problem: problem,
                empty: emptyText == null
                    ? null
                    : Text(
                        emptyText,
                        style: AppTypography.body.style(
                          AppPanelColors.of(context).secondary,
                        ),
                      ),
                lead: lead,
                footer: footer,
                shows: shows,
                onRefresh: onRefresh,
                onLoadMore: onLoadMore,
                onFinishProfile: onFinishProfile,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _top(BuildContext context) {
    final title = this.title;
    final subtitle = this.subtitle;
    final filters = this.filters;
    return [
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
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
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
    ];
  }

  static Widget _inset(Widget child) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    sliver: SliverToBoxAdapter(child: child),
  );
}
