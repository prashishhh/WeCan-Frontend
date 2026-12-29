import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/area/area_button.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/communities/widgets/community_entry.dart';
import 'package:we_can/features/discovery/presentation/communities/widgets/own_communities.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';

/// The Communities tab: what waits for the person, the communities they are
/// in, and then the others around a city. Nothing shows twice.
class CommunitiesPage extends ConsumerWidget {
  const CommunitiesPage({
    required this.onOpen,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  static const _type = ItemType.community;
  static const _messageShare = 0.1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final own = ref.watch(ownEntriesProvider(_type));
    // A failure only leaves these out; the city is useful without them.
    final entries = own.value ?? const <OwnEntry>[];
    final filter = ref.watch(listFilterProvider(_type));
    // The home page knows the saved area, and says which one it shows.
    final home = ref.watch(homeControllerProvider);
    final area = home.value?.home.area;
    final query = (type: _type, area: area, filter: filter, text: null);
    final AsyncValue<PagedItems<DiscoveryItem>> list;
    if (home.isReloading || (!home.hasValue && home.isLoading)) {
      list = const AsyncLoading();
    } else if (!home.hasValue) {
      list = AsyncError(home.error!, home.stackTrace!);
    } else {
      ref.listen(itemListProvider(query), (_, next) {
        if (next.error case AppException(failure: AppFailure.unauthorized)) {
          onSessionEnded();
        }
      });
      list = ref.watch(itemListProvider(query));
    }
    // The page waits for them, or it would jump when they arrive.
    final isStarting =
        (own.isLoading && !own.hasValue) || (list.isLoading && !home.hasValue);
    final hasFailed = !isStarting && list.hasError && !list.isLoading;
    final loaded = list.value;
    final hasNone =
        !isStarting &&
        !hasFailed &&
        filter == ListFilter.none &&
        loaded != null &&
        loaded.items.isEmpty &&
        loaded.nextCursor == null;
    final ids = {for (final entry in entries) entry.ref.id};
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PagedList<DiscoveryItem>(
          top: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _title(context, strings, canMake: !hasNone && !hasFailed),
                  if (!isStarting) ..._own(entries),
                  if (!isStarting && !hasFailed)
                    PageInset(
                      child: AreaButton(
                        area: area,
                        size: AreaButtonSize.heading,
                        onTap: () => chooseArea(context, ref),
                      ),
                    ),
                  if (!isStarting && !hasFailed && !hasNone)
                    _filters(ref, strings, filter),
                  const SizedBox(height: AppSpacing.medium),
                ],
              ),
            ),
          ],
          list: isStarting ? const AsyncLoading() : list,
          loading: Align(
            alignment: Alignment.topCenter,
            child: CommunitiesSkeleton(hasTiles: isStarting),
          ),
          problem: (error) => _problem(context, ref, error),
          empty: hasNone
              ? _none(context, ref, strings, area)
              : _Quiet(
                  filter == ListFilter.none
                      ? strings.communitiesAllYours
                      : strings.listsNothingFits,
                ),
          arrange: (items) => [
            for (final item in items)
              if (!ids.contains(item.id)) item,
          ],
          itemBuilder: (context, item, before) => CommunityEntry(
            key: ValueKey(item.id),
            community: item as Community,
            // Without tiles the page needs one picture to begin with.
            showsCover: before == null && entries.isEmpty,
            onTap: () => onOpen(ItemDestination(item)),
          ),
          onRefresh: () => _refresh(context, ref, query),
          onLoadMore: ({again = false}) =>
              ref.read(itemListProvider(query).notifier).loadMore(again: again),
          onFinishProfile: () => onOpen(const FinishProfileDestination()),
        ),
      ),
    );
  }

  Widget _title(
    BuildContext context,
    AppLocalizations strings, {
    required bool canMake,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenEdge,
      AppSpacing.small,
      AppSpacing.screenEdge,
      AppSpacing.medium,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          Semantics(
            header: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: AreaButton.maxTitleScale,
              child: Text(
                strings.sectionCommunities,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
          ),
          if (canMake)
            PillButton(
              label: strings.communitiesMakeOne,
              semanticLabel: strings.communitiesMake,
              kind: PillKind.quiet,
              onTap: () => onOpen(const MakeCommunityDestination()),
            ),
        ],
      ),
    ),
  );

  /// What needs an answer, and then the person's own.
  List<Widget> _own(List<OwnEntry> entries) {
    final toAnswer = [
      for (final entry in entries)
        if (entry.standing == OwnStanding.invited || entry.waiting > 0) entry,
    ];
    final tiles = [
      for (final entry in entries)
        if (entry.standing != OwnStanding.invited) entry,
    ];
    return [
      for (final entry in toAnswer)
        PageInset(
          child: CommunityToAnswer(
            key: ValueKey(entry.ref),
            entry: entry,
            onOpen: () => onOpen(OwnEntryDestination(entry)),
            onAnswer: () => onOpen(
              entry.standing == OwnStanding.invited
                  ? OwnEntryDestination(entry)
                  : CommunityPartDestination(
                      entry.ref.id,
                      CommunityPart.requests,
                    ),
            ),
          ),
        ),
      if (tiles.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.large),
          child: OwnCommunities(
            entries: tiles,
            onOpen: (entry) => onOpen(OwnEntryDestination(entry)),
          ),
        ),
    ];
  }

  Widget _filters(WidgetRef ref, AppLocalizations strings, ListFilter chosen) {
    final categories =
        ref.watch(listCategoriesProvider(_type)).value ?? const <Choice>[];
    // Without categories there is nothing to choose.
    if (categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.small),
      child: ChoiceChips(
        label: strings.listsFilter,
        options: [
          (ListFilter.none, strings.listsAll),
          for (final category in categories)
            (ListFilter.category(category.code), category.name),
        ],
        chosen: chosen,
        onTap: ref.read(listFilterProvider(_type).notifier).choose,
      ),
    );
  }

  Widget _none(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations strings,
    Area? area,
  ) => Padding(
    padding: EdgeInsets.only(
      top: MediaQuery.sizeOf(context).height * _messageShare,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.small,
      children: [
        PageMessage(
          title: strings.communitiesNone,
          message: area == null
              ? strings.communitiesNoneNepal
              : strings.communitiesNoneBody(area.name),
          actionLabel: strings.communitiesMake,
          onAction: () => onOpen(const MakeCommunityDestination()),
        ),
        if (area != null)
          WeCanButton(
            label: strings.communitiesOtherCity,
            kind: WeCanButtonKind.tonal,
            onPressed: () => chooseArea(context, ref),
          ),
      ],
    ),
  );

  Widget _problem(BuildContext context, WidgetRef ref, Object? error) {
    final strings = AppLocalizations.of(context);
    void retry() => _again(ref);
    if (error is! AppException || !isAboutConnection(error)) {
      return LoadProblem(
        error: error,
        onRetry: retry,
        onFinishProfile: () => onOpen(const FinishProfileDestination()),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.sizeOf(context).height * _messageShare,
        ),
        child: PageInset(
          child: PageMessage(
            title: strings.meetOffline,
            message: strings.communitiesOffline,
            actionLabel: strings.tryAgain,
            onAction: retry,
          ),
        ),
      ),
    );
  }

  static void _again(WidgetRef ref) {
    if (!ref.read(homeControllerProvider).hasValue) {
      ref.invalidate(homeControllerProvider);
    }
    ref
      ..invalidate(ownEntriesProvider(_type))
      ..invalidate(listCategoriesProvider(_type))
      ..invalidate(itemListProvider);
  }

  Future<void> _refresh(
    BuildContext context,
    WidgetRef ref,
    ItemListQuery query,
  ) async {
    // Without the home page there is no area to ask for.
    if (!ref.read(homeControllerProvider).hasValue) return _again(ref);
    final provider = itemListProvider(query);
    final hadList = ref.read(provider).hasValue;
    ref
      ..invalidate(ownEntriesProvider(_type))
      ..invalidate(listCategoriesProvider(_type));
    final worked = await ref.read(provider.notifier).refresh();
    // Without a list the page itself says what went wrong.
    if (worked || !hadList || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).refreshFailed)),
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.body.style(AppPanelColors.of(context).secondary),
  );
}
