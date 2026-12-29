import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// The people the person blocked.
final blockedPeopleProvider =
    AsyncNotifierProvider.autoDispose<
      BlockedPeopleController,
      PagedItems<BlockedPerson>
    >(BlockedPeopleController.new, retry: (_, _) => null);

class BlockedPeopleController extends PagedController<BlockedPerson> {
  @override
  Future<ListPage<BlockedPerson>> load(String? cursor) =>
      ref.read(blockListRepositoryProvider).blockedPeople(cursor: cursor);

  @override
  PhotoLinks? photoOf(BlockedPerson item) => null;

  @override
  String idOf(BlockedPerson item) => item.userId;

  Future<void> unblock(BlockedPerson person) async {
    await ref.read(blockListRepositoryProvider).unblock(person.userId);
    if (!ref.mounted) return;
    change(
      (items) => [
        for (final one in items)
          if (one.userId != person.userId) one,
      ],
    );
    // They can appear there again.
    ref
      ..invalidate(homeControllerProvider)
      ..invalidate(itemListProvider);
  }
}
