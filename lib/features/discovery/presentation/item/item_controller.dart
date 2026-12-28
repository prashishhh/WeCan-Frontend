import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_header.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';
import 'package:we_can/features/discovery/presentation/saved/saved_controller.dart';

/// What the page of one thing shows.
final class ItemPageData {
  const ItemPageData({required this.details, required this.isSaved});

  final ItemDetails details;

  /// Null when it cannot be saved or could not be read. The bookmark is
  /// then left out instead of showing a guess.
  final bool? isSaved;
}

/// Supplies the page of one thing.
final itemControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ItemController, ItemPageData, ItemRef>(
      ItemController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class ItemController extends AsyncNotifier<ItemPageData> {
  ItemController(this.itemRef);

  final ItemRef itemRef;

  ItemRepository get _repository => ref.read(itemRepositoryProvider);

  @override
  Future<ItemPageData> build() async {
    final saved = _isSaved();
    final details = await _repository.details(itemRef);
    final isSaved = await saved;
    reloadWhenPhotosExpire(
      ref,
      photoOf(details.item)?.expiresAt,
      ref.read(clockProvider)(),
    );
    return ItemPageData(details: details, isSaved: isSaved);
  }

  Future<bool?> _isSaved() async {
    if (!itemRef.canBeSaved) return null;
    try {
      return await _repository.isSaved(itemRef);
    } on AppException {
      return null;
    }
  }

  /// Turns the bookmark over at once, and back again when it fails.
  Future<void> toggleSaved() async {
    final data = state.value;
    final isSaved = data?.isSaved;
    if (data == null || isSaved == null) return;
    _showSaved(!isSaved);
    try {
      await _repository.setSaved(itemRef, saved: !isSaved);
      if (ref.mounted) ref.invalidate(savedItemsProvider);
    } on AppException {
      if (ref.mounted) _showSaved(isSaved);
      rethrow;
    }
  }

  void _showSaved(bool isSaved) {
    final data = state.value;
    if (data == null) return;
    state = AsyncData(ItemPageData(details: data.details, isSaved: isSaved));
  }

  /// Sends one change, then loads what it led to: a place to meet, say, is
  /// told only to people who are in. Throws when the change was refused.
  Future<void> change(
    Future<void> Function(ItemRepository repository) send,
  ) async {
    await send(_repository);
    if (ref.mounted) await reload();
  }

  /// Loads the page, the home page and the person's own lists again. What is on screen
  /// stays there, also when this fails.
  Future<void> reload() async {
    ref
      ..invalidate(homeControllerProvider)
      ..invalidate(ownEntriesProvider)
      ..invalidateSelf();
    try {
      await future;
    } on AppException {
      // The page keeps what it had. The next press reports a failure.
    }
  }
}
