import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/presentation/area/area_button.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_row.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/own_entries.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// The whole list behind one row of the home page, in the same area.
///
/// Communities the person belongs to and opportunities they applied for
/// come first, and are not repeated below.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = section.type;
    final provider = itemListProvider(type);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final list = ref.watch(provider);
    final own = _hasOwn(type) ? ref.watch(ownEntriesProvider(type)) : null;
    // A failure only leaves these out; the list is useful without them.
    final entries = own?.value ?? const <OwnEntry>[];
    final ids = {for (final entry in entries) entry.ref.id};
    bool isOther(DiscoveryItem item) => !ids.contains(item.id);
    return PagedListPage<DiscoveryItem>(
      title: section.title(strings),
      subtitle: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: AreaButton(
          area: ref.watch(
            homeControllerProvider.select((state) => state.value?.home.area),
          ),
          onTap: () => chooseArea(context, ref),
        ),
      ),
      emptyText: entries.isEmpty ? section.empty(strings) : null,
      lead: entries.isEmpty
          ? null
          : OwnEntries(
              type: type,
              entries: entries,
              // A card that has loaded knows the picture.
              cards: list.value?.items ?? const [],
              hasMore: list.value?.items.any(isOther) ?? false,
              onOpen: (entry) => onOpen(OwnEntryDestination(entry)),
            ),
      // The list waits for them, or it would jump when they arrive.
      list: own != null && own.isLoading && !own.hasValue
          ? const AsyncLoading()
          : list,
      isShown: isOther,
      itemBuilder: (context, item) => ItemRow(
        item: item,
        text: text,
        onTap: () => onOpen(ItemDestination(item)),
      ),
      // The licence asks for the credit wherever the places are listed.
      footer: type == ItemType.place
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: SmallLink(
                label: strings.placesCredit,
                onPanel: false,
                onTap: () => _openCredit(context, ref),
              ),
            )
          : null,
      onBack: onBack,
      onRefresh: () => _refresh(context, ref),
      onLoadMore: ref.read(provider.notifier).loadMore,
      onFinishProfile: () => onOpen(const FinishProfileDestination()),
    );
  }

  static bool _hasOwn(ItemType type) =>
      type == ItemType.community || type == ItemType.opportunity;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final hadList = ref.read(itemListProvider(section.type)).hasValue;
    ref.invalidate(ownEntriesProvider(section.type));
    final worked = await ref
        .read(itemListProvider(section.type).notifier)
        .refresh();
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
