import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Which list to load. Another area or filter is another list, so one never
/// shows under the name of the other. A null area means all of Nepal.
/// [text] narrows it to what a search finds.
typedef ItemListQuery = ({
  ItemType type,
  Area? area,
  ListFilter filter,
  String? text,
});

/// Supplies one whole list.
final itemListProvider = AsyncNotifierProvider.autoDispose
    .family<ItemListController, PagedItems<DiscoveryItem>, ItemListQuery>(
      ItemListController.new,
      retry: (_, _) => null,
    );

class ItemListController extends PagedController<DiscoveryItem> {
  ItemListController(this.query);

  final ItemListQuery query;

  @override
  Future<ListPage<DiscoveryItem>> load(String? cursor) {
    final (:type, :area, :filter, :text) = query;
    return ref
        .read(listRepositoryProvider)
        .browse(
          type,
          area: area,
          category: filter.category,
          days: filter.days,
          text: text,
          cursor: cursor,
        );
  }

  @override
  PhotoLinks? photoOf(DiscoveryItem item) => item.picture;

  @override
  String idOf(DiscoveryItem item) => item.id;
}

/// Supplies what of one kind is the person's own. It leads the list.
final ownEntriesProvider = FutureProvider.autoDispose
    .family<List<OwnEntry>, ItemType>(
      (ref, type) => ref.watch(listRepositoryProvider).own(type),
      retry: (_, _) => null,
    );
