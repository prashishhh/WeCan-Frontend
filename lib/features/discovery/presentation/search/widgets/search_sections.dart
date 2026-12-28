import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/section_header.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_entry.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/places_credit.dart';

/// What a search found, kind by kind in the order of the home page. A kind
/// without results is left out.
class SearchSections extends ConsumerWidget {
  const SearchSections({
    required this.results,
    required this.onOpen,
    required this.onSeeAll,
    super.key,
  });

  final SearchResults results;
  final ValueChanged<DiscoveryItem> onOpen;
  final ValueChanged<HomeSection> onSeeAll;

  /// Few enough to see the next kind without scrolling far.
  static const _ofEach = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: AppSpacing.large + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (final section in HomeSection.values)
          if (results.of(section.type) case final items
              when items.isNotEmpty) ...[
            SectionHeader(
              title: section.title(strings),
              actionLabel: strings.homeSeeAll,
              actionSemanticLabel: strings.homeSeeAllOf(section.title(strings)),
              onAction: items.length > _ofEach ? () => onSeeAll(section) : null,
            ),
            for (final item in items.take(_ofEach))
              Padding(
                key: ValueKey((section, item.id)),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenEdge,
                  AppSpacing.extraSmall,
                  AppSpacing.screenEdge,
                  AppSpacing.mediumLarge,
                ),
                child: ItemEntry(
                  item: item,
                  text: text,
                  isCompact: true,
                  onTap: () => onOpen(item),
                ),
              ),
            if (section == HomeSection.places) const PlacesCredit(),
          ],
      ],
    );
  }
}
