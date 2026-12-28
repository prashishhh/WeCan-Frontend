import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/listed_item.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/places_credit.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';

/// Everything of one kind that a search finds, page by page.
class SearchListPage extends ConsumerWidget {
  const SearchListPage({
    required this.search,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final SearchListDestination search;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final section = search.section;
    final provider = itemListProvider((
      type: section.type,
      area: search.area,
      filter: ListFilter.none,
      text: search.text,
    ));
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final list = ref.watch(provider);
    return PagedListPage<DiscoveryItem>(
      title: section.title(strings),
      subtitle: Text(
        strings.searchFor(search.text),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.title2.style(AppPanelColors.of(context).secondary),
      ),
      emptyText: strings.searchNothing(search.text),
      list: list,
      itemBuilder: (context, item, before) => ListedItem(
        item: item,
        before: before,
        text: text,
        onTap: () => onOpen(ItemDestination(item)),
      ),
      footer: section == HomeSection.places ? const PlacesCredit() : null,
      onBack: onBack,
      onRefresh: () async {
        final hadList = ref.read(provider).hasValue;
        final worked = await ref.read(provider.notifier).refresh();
        // Without a list the page itself says what went wrong.
        if (worked || !hadList || !context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.refreshFailed)));
      },
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
      onFinishProfile: () => onOpen(const FinishProfileDestination()),
    );
  }
}
