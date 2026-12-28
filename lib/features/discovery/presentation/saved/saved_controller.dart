import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies what the person saved of one kind, or of every kind for null.
final savedItemsProvider = AsyncNotifierProvider.autoDispose
    .family<SavedController, PagedItems<SavedItem>, ItemType?>(
      SavedController.new,
      retry: (_, _) => null,
    );

class SavedController extends PagedController<SavedItem> {
  SavedController(this.type);

  final ItemType? type;

  @override
  Future<ListPage<SavedItem>> load(String? cursor) =>
      ref.read(savedRepositoryProvider).saved(type: type, cursor: cursor);

  @override
  PhotoLinks? photoOf(SavedItem item) => item.cover ?? item.host?.photo;

  @override
  String idOf(SavedItem item) => '${item.ref.type.name}/${item.ref.id}';

  /// Takes [item] off the list at once, and brings the list back when that
  /// fails. Returns whether it worked.
  Future<bool> remove(SavedItem item) async {
    change(
      (items) => [
        for (final one in items)
          if (one.ref != item.ref) one,
      ],
    );
    try {
      await ref.read(itemRepositoryProvider).setSaved(item.ref, saved: false);
      return true;
    } on AppException {
      if (ref.mounted) ref.invalidateSelf();
      return false;
    }
  }
}
