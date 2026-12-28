import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the whole list of one kind of thing, in the area of the home
/// page.
final itemListProvider = AsyncNotifierProvider.autoDispose
    .family<ItemListController, PagedItems<DiscoveryItem>, ItemType>(
      ItemListController.new,
      retry: (_, _) => null,
    );

class ItemListController extends PagedController<DiscoveryItem> {
  ItemListController(this.type);

  final ItemType type;
  Area? _area;

  @override
  Future<PagedItems<DiscoveryItem>> build() async {
    // The home page knows the saved area. It is asked instead of the
    // chosen one, because a list without an area covers all of Nepal.
    try {
      _area = await ref.watch(
        homeControllerProvider.selectAsync((data) => data.home.area),
      );
    } on ProviderException catch (error) {
      // Shown here like a failure of the list itself.
      Error.throwWithStackTrace(error.exception, error.stackTrace);
    }
    return super.build();
  }

  @override
  Future<ListPage<DiscoveryItem>> load(String? cursor) => ref
      .read(listRepositoryProvider)
      .browse(type, area: _area, cursor: cursor);

  @override
  PhotoLinks? photoOf(DiscoveryItem item) => item.picture;

  @override
  String idOf(DiscoveryItem item) => item.id;

  @override
  Future<bool> refresh() {
    // Without the home page there is no area to ask for.
    if (ref.read(homeControllerProvider).hasError) {
      ref.invalidate(homeControllerProvider);
    }
    return super.refresh();
  }
}

/// Supplies what of one kind is the person's own. It leads the list.
final ownEntriesProvider = FutureProvider.autoDispose
    .family<List<OwnEntry>, ItemType>(
      (ref, type) => ref.watch(listRepositoryProvider).own(type),
      retry: (_, _) => null,
    );
