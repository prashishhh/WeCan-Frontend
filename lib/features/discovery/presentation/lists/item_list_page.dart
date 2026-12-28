import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';
import 'package:we_can/features/discovery/presentation/area/area_button.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_entry.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// The whole list behind one row of the home page, in the same area.
///
/// Plans stand under their day. Communities the person belongs to and
/// opportunities they applied for come first, and are not repeated below.
class ItemListPage extends ConsumerWidget {
  const ItemListPage({
    required this.section,
    required this.onOpen,
    required this.onSessionEnded,
    this.onBack,
    super.key,
  });

  final HomeSection section;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  /// Null when the list is a tab of its own.
  final VoidCallback? onBack;

  /// Between two items. White space tells them apart, not a line.
  static const _gap = AppSpacing.large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = section.type;
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final own = _hasOwn(type) ? ref.watch(ownEntriesProvider(type)) : null;
    // A failure only leaves these out; the list is useful without them.
    final allOwn = own?.value ?? const <OwnEntry>[];
    final chosen = ref.watch(listFilterProvider(type));
    // Someone may leave their last community while only those are shown.
    final filter = chosen.isOwn && allOwn.isEmpty ? ListFilter.none : chosen;
    // The home page knows the saved area, and says which one it shows. A
    // list without an area covers all of Nepal, so it waits for the answer.
    final home = ref.watch(homeControllerProvider);
    final area = home.value?.home.area;
    final query = (
      type: type,
      area: area,
      // The person's own have no request of their own: they are shown
      // without the rest of the whole list, which knows their pictures.
      filter: filter.isOwn ? ListFilter.none : filter,
    );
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
    final hasFilter = filter != ListFilter.none;
    final entries = hasFilter && !filter.isOwn ? const <OwnEntry>[] : allOwn;
    final ids = {for (final entry in entries) entry.ref.id};
    // An entry has no picture, so it borrows the card once that has loaded.
    final cards = {
      for (final item in list.value?.items ?? const <DiscoveryItem>[])
        item.id: item,
    };
    return PagedListPage<DiscoveryItem>(
      title: section.title(strings),
      subtitle: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: AreaButton(
          area: area,
          endsTitle: true,
          onTap: () => chooseArea(context, ref),
        ),
      ),
      filters: _filters(ref, strings, filter, hasOwn: allOwn.isNotEmpty),
      emptyText: entries.isNotEmpty
          ? null
          : hasFilter
          ? strings.listsNothingFits
          : section.empty(strings),
      lead: entries.isEmpty
          ? null
          : Column(
              children: [
                for (final entry in entries)
                  _own(context, entry, cards[entry.ref.id], text),
              ],
            ),
      // The list waits for them, or it would jump when they arrive.
      list: own != null && own.isLoading && !own.hasValue
          ? const AsyncLoading()
          : list,
      isShown: (item) => !filter.isOwn && !ids.contains(item.id),
      itemBuilder: (context, item, before) => _item(item, before, text),
      // The licence asks for the credit wherever the places are listed.
      footer: type == ItemType.place
          ? SmallLink(
              label: strings.placesCredit,
              onPanel: false,
              onTap: () => _openCredit(context, ref),
            )
          : null,
      onBack: onBack,
      onRefresh: () => _refresh(context, ref, query),
      onLoadMore: ({again = false}) {
        if (filter.isOwn) return;
        ref.read(itemListProvider(query).notifier).loadMore(again: again);
      },
      onFinishProfile: () => onOpen(const FinishProfileDestination()),
    );
  }

  static bool _hasOwn(ItemType type) =>
      type == ItemType.community || type == ItemType.opportunity;

  /// Plans are narrowed by day, everything else by category.
  Widget? _filters(
    WidgetRef ref,
    AppLocalizations strings,
    ListFilter chosen, {
    required bool hasOwn,
  }) {
    final type = section.type;
    final isPlan = type == ItemType.activity || type == ItemType.event;
    final options = isPlan
        ? [
            (ListFilter.none, strings.listsAnyDay),
            (const ListFilter.days(PlanDays.today), strings.dayToday),
            (const ListFilter.days(PlanDays.tomorrow), strings.dayTomorrow),
            (const ListFilter.days(PlanDays.thisWeek), strings.listsThisWeek),
          ]
        : [
            (ListFilter.none, strings.listsAll),
            if (hasOwn)
              (
                const ListFilter.own(),
                type == ItemType.community
                    ? strings.listsOwnCommunities
                    : strings.listsOwnApplications,
              ),
            for (final category
                in ref.watch(listCategoriesProvider(type)).value ??
                    const <Choice>[])
              (ListFilter.category(category.code), category.name),
          ];
    // Without categories there is nothing to choose.
    if (options.length == 1) return null;
    return ChoiceChips(
      label: strings.listsFilter,
      options: options,
      chosen: chosen,
      onTap: ref.read(listFilterProvider(type).notifier).choose,
    );
  }

  Widget _item(DiscoveryItem item, DiscoveryItem? before, DiscoveryText text) {
    final startsAt = _startOf(item);
    final previous = before == null ? null : _startOf(before);
    final beginsDay =
        startsAt != null &&
        (previous == null ||
            NepalTime.dayOf(previous) != NepalTime.dayOf(startsAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (beginsDay)
          Padding(
            padding: EdgeInsets.only(
              top: before == null ? 0 : AppSpacing.small,
              bottom: AppSpacing.smallMedium,
            ),
            child: DayTitle(moment: startsAt, text: text),
          ),
        ItemEntry(
          item: item,
          text: text,
          onTap: () => onOpen(ItemDestination(item)),
        ),
        const SizedBox(height: _gap),
      ],
    );
  }

  Widget _own(
    BuildContext context,
    OwnEntry entry,
    DiscoveryItem? card,
    DiscoveryText text,
  ) {
    final standing = text.strings.listsStanding(entry.standing.name);
    void open() => onOpen(OwnEntryDestination(entry));
    return Padding(
      key: ValueKey(entry.ref),
      padding: const EdgeInsets.only(bottom: _gap),
      child: card != null
          ? ItemEntry(item: card, text: text, standing: standing, onTap: open)
          : TitleEntry(
              words: (above: standing, name: entry.title, below: null),
              onTap: open,
            ),
    );
  }

  static DateTime? _startOf(DiscoveryItem item) => switch (item) {
    Activity(:final startsAt) || Event(:final startsAt) => startsAt,
    _ => null,
  };

  Future<void> _refresh(
    BuildContext context,
    WidgetRef ref,
    ItemListQuery query,
  ) async {
    // Without the home page there is no area to ask for.
    if (!ref.read(homeControllerProvider).hasValue) {
      return ref.invalidate(homeControllerProvider);
    }
    final provider = itemListProvider(query);
    final hadList = ref.read(provider).hasValue;
    ref
      ..invalidate(ownEntriesProvider(query.type))
      ..invalidate(listCategoriesProvider(query.type));
    final worked = await ref.read(provider.notifier).refresh();
    // Without a list the page itself says what went wrong.
    if (worked || !hadList || !context.mounted) return;
    _say(context, AppLocalizations.of(context).refreshFailed);
  }

  Future<void> _openCredit(BuildContext context, WidgetRef ref) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(openStreetMapCopyright);
    if (opened || !context.mounted) return;
    _say(context, AppLocalizations.of(context).linkOpenFailed);
  }

  static void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}
