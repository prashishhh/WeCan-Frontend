import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/area/area_button.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunities_controllers.dart';
import 'package:we_can/features/discovery/presentation/opportunities/widgets/opportunities_message.dart';
import 'package:we_can/features/discovery/presentation/opportunities/widgets/opportunity_entry.dart';
import 'package:we_can/features/discovery/presentation/opportunities/widgets/opportunity_filter_sheet.dart';
import 'package:we_can/features/discovery/presentation/opportunities/widgets/own_opportunity_entry.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';

enum _Show { all, yours, filter }

/// All opportunities in an area, the newest first, and what the person made
/// and applied for.
class OpportunitiesPage extends ConsumerStatefulWidget {
  const OpportunitiesPage({
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    this.startsWithYours = false,
    super.key,
  });

  /// Whether it opens on what the person made and applied for.
  final bool startsWithYours;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<OpportunitiesPage> createState() => _OpportunitiesPageState();
}

class _OpportunitiesPageState extends ConsumerState<OpportunitiesPage> {
  late var _isYours = widget.startsWithYours;

  /// All of Nepal instead of the area of the home page.
  var _isAnywhere = false;
  var _filter = OpportunityFilter.none;

  AppLocalizations get _strings => AppLocalizations.of(context);

  void _endWhenAsked(Object? error) {
    if (error case AppException(failure: AppFailure.unauthorized)) {
      widget.onSessionEnded();
    }
  }

  void _show(_Show show) => switch (show) {
    _Show.all => _narrow(OpportunityFilter.none),
    _Show.yours => setState(() {
      _isYours = true;
      _filter = OpportunityFilter.none;
    }),
    _Show.filter => _chooseFilter(),
  };

  void _narrow(OpportunityFilter filter) => setState(() {
    _isYours = false;
    _filter = filter;
  });

  Future<void> _chooseArea() async {
    final choice = await showAreaPicker(
      context,
      isAway: _isAnywhere || ref.read(chosenAreaProvider) != null,
    );
    if (choice == null || !mounted) return;
    ref.read(chosenAreaProvider.notifier).choose(choice.area);
    setState(() => _isAnywhere = false);
  }

  Future<void> _chooseFilter() async {
    final filter = await showOpportunityFilter(context, chosen: _filter);
    if (filter != null && mounted) _narrow(filter);
  }

  @override
  Widget build(BuildContext context) {
    // The home page knows the saved area, and says which one it shows.
    final home = ref.watch(homeControllerProvider);
    final area = _isAnywhere ? null : home.value?.home.area;
    return _isYours ? _yours(area) : _all(area, home);
  }

  Widget _all(Area? area, AsyncValue<HomeData> home) {
    final provider = opportunitiesProvider((area: area, filter: _filter));
    final AsyncValue<PagedItems<Opportunity>> list;
    if (!_isAnywhere &&
        (home.isReloading || (!home.hasValue && home.isLoading))) {
      list = const AsyncLoading();
    } else if (!_isAnywhere && !home.hasValue) {
      list = AsyncError(home.error!, home.stackTrace!);
    } else {
      ref.listen(provider, (_, next) => _endWhenAsked(next.error));
      list = ref.watch(provider);
    }
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final hasFilter = _filter != OpportunityFilter.none;
    final isEmpty =
        list.value != null &&
        list.value!.items.isEmpty &&
        list.value!.nextCursor == null;
    return _page<Opportunity>(
      area,
      list: list,
      shows: _Show.all,
      lead: !isEmpty
          ? null
          : hasFilter
          ? OpportunitiesMessage(
              title: _strings.opportunitiesNoFit,
              message: _strings.opportunitiesNoFitBody,
              action: PillButton(
                label: _strings.opportunitiesClearFilters,
                kind: PillKind.quiet,
                onTap: () => _narrow(OpportunityFilter.none),
              ),
            )
          : area == null
          ? OpportunitiesMessage(
              title: _strings.opportunitiesEmptyNepal,
              message: _strings.opportunitiesEmptyNepalBody,
            )
          : OpportunitiesMessage(
              title: _strings.opportunitiesEmptyTitle(area.name),
              message: _strings.opportunitiesEmptyBody,
              action: PillButton(
                label: _strings.opportunitiesAllNepal,
                kind: PillKind.quiet,
                onTap: () => setState(() => _isAnywhere = true),
              ),
            ),
      itemBuilder: (context, item, _) => Padding(
        key: ValueKey(item.id),
        padding: const EdgeInsets.only(bottom: _gap),
        child: OpportunityEntry.of(
          item,
          text: text,
          onTap: () => widget.onOpen(ItemDestination(item)),
        ),
      ),
      onRefresh: () async {
        if (!_isAnywhere && !ref.read(homeControllerProvider).hasValue) {
          return ref.invalidate(homeControllerProvider);
        }
        final hadList = ref.read(provider).hasValue;
        _said(
          worked: await ref.read(provider.notifier).refresh(),
          hadList: hadList,
        );
      },
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
    );
  }

  Widget _yours(Area? area) {
    final provider = ownOpportunitiesProvider;
    ref.listen(provider, (_, next) => _endWhenAsked(next.error));
    final list = ref.watch(provider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return _page<OwnRow>(
      area,
      list: list,
      shows: _Show.yours,
      lead: list.value?.items.isEmpty ?? false
          ? OpportunitiesMessage(
              title: _strings.opportunitiesNoneTitle,
              message: _strings.opportunitiesNoneBody,
            )
          : null,
      itemBuilder: (context, row, before) => Padding(
        padding: const EdgeInsets.only(bottom: _gap),
        child: OwnOpportunityRow(
          row: row,
          before: before,
          text: text,
          onOpen: widget.onOpen,
        ),
      ),
      onRefresh: () async {
        final hadList = ref.read(provider).hasValue;
        _said(
          worked: await ref.read(provider.notifier).refresh(),
          hadList: hadList,
        );
      },
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
    );
  }

  /// Between two entries. White space tells them apart, not a line.
  static const _gap = 40.0;

  /// Without a list the page itself says what went wrong.
  void _said({required bool worked, required bool hadList}) {
    if (worked || !hadList || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_strings.refreshFailed)));
  }

  /// The same head for everything the page shows.
  Widget _page<T>(
    Area? area, {
    required AsyncValue<PagedItems<T>> list,
    required _Show shows,
    required Widget? lead,
    required Widget Function(BuildContext context, T item, T? before)
    itemBuilder,
    required Future<void> Function() onRefresh,
    required void Function({bool again}) onLoadMore,
  }) => PagedListPage<T>(
    header: _Bar(
      onBack: widget.onBack,
      onMake: () => widget.onOpen(const MakeOpportunityDestination()),
    ),
    title: HomeSection.opportunities.title(_strings),
    subtitle: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      child: AreaButton(
        area: area,
        size: AreaButtonSize.title,
        onTap: _chooseArea,
      ),
    ),
    filters: _chips(),
    emptyText: null,
    lead: lead,
    shows: shows,
    loading: OpportunitiesSkeleton(label: _strings.homeLoading),
    problem: (error) => _problem(error, onRefresh),
    list: list,
    itemBuilder: itemBuilder,
    onBack: null,
    onRefresh: onRefresh,
    onLoadMore: onLoadMore,
    onFinishProfile: () => widget.onOpen(const FinishProfileDestination()),
  );

  Widget _chips() {
    final filters = _filter.count;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: ChoiceChips<_Show>(
        label: _strings.listsFilter,
        options: [
          (_Show.all, _strings.listsAll),
          (_Show.yours, _strings.opportunitiesYours),
          (
            _Show.filter,
            filters == 0
                ? _strings.opportunitiesFilter
                : _strings.opportunitiesFilters(filters),
          ),
        ],
        chosen: _isYours
            ? _Show.yours
            : filters > 0
            ? _Show.filter
            : _Show.all,
        onTap: _show,
      ),
    );
  }

  Widget _problem(Object? error, Future<void> Function() onRetry) {
    final isOffline = error is AppException && isAboutConnection(error);
    return Align(
      alignment: Alignment.topCenter,
      child: PageInset(
        child: OpportunitiesMessage(
          title: isOffline ? _strings.offlineTitle : _strings.homeFailedTitle,
          message: isOffline
              ? _strings.opportunitiesOffline
              : _strings.homeFailedBody,
          action: WeCanButton(label: _strings.tryAgain, onPressed: onRetry),
        ),
      ),
    );
  }
}

/// The way back, and the way to a new one.
class _Bar extends StatelessWidget {
  const _Bar({required this.onBack, required this.onMake});

  final VoidCallback onBack;
  final VoidCallback onMake;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.extraSmall,
        AppSpacing.screenEdge,
        AppSpacing.extraSmall,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          RoundIconButton(
            icon: AppIcons.back,
            label: strings.backLabel,
            onTap: onBack,
          ),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: PillButton(
              label: strings.opportunityMake,
              semanticLabel: strings.opportunityMakeTitle,
              onTap: onMake,
            ),
          ),
        ],
      ),
    );
  }
}
