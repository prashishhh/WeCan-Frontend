import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';

/// Loads a long list page by page. A list says where its pages come from,
/// which picture an item shows and what identifies it.
abstract class PagedController<T> extends AsyncNotifier<PagedItems<T>> {
  Future<ListPage<T>> load(String? cursor);

  /// The picture of [item], whose link stops working after a while.
  PhotoLinks? photoOf(T item);

  /// Tells items apart. A list can move between two pages, and the same
  /// item must not show twice.
  String idOf(T item);

  @override
  Future<PagedItems<T>> build() async {
    final page = await load(null);
    final expiry = page.items
        .map((item) => photoOf(item)?.expiresAt)
        .nonNulls
        .fold<DateTime?>(
          null,
          (first, next) => first == null || next.isBefore(first) ? next : first,
        );
    reloadWhenPhotosExpire(ref, expiry, ref.read(clockProvider)());
    return PagedItems(items: page.items, nextCursor: page.nextCursor);
  }

  /// Adds the next page. Does nothing while one is on its way or when
  /// everything is loaded. After a failure it only works when the person
  /// asked [again], so scrolling never repeats a request that fails.
  Future<void> loadMore({bool again = false}) async {
    final before = state.value;
    final cursor = before?.nextCursor;
    if (before == null || cursor == null || before.isLoadingMore) return;
    if (state.isLoading || (before.moreFailed && !again)) return;
    state = AsyncData(
      PagedItems(items: before.items, nextCursor: cursor, isLoadingMore: true),
    );
    ListPage<T>? page;
    try {
      page = await load(cursor);
    } on AppException {
      // Said at the end of the list, with a button to try again.
    }
    if (!ref.mounted) return;
    final current = state.value;
    // A refresh that started meanwhile begins at the first page again.
    if (current == null || state.isLoading || current.nextCursor != cursor) {
      return;
    }
    if (page == null) {
      state = AsyncData(
        PagedItems(items: current.items, nextCursor: cursor, moreFailed: true),
      );
      return;
    }
    final known = {for (final item in current.items) idOf(item)};
    state = AsyncData(
      PagedItems(
        items: [
          ...current.items,
          for (final item in page.items)
            if (known.add(idOf(item))) item,
        ],
        nextCursor: page.nextCursor,
      ),
    );
  }

  /// Loads the first page again. What is on screen stays there, also when
  /// this fails. Returns whether it worked.
  Future<bool> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
      return true;
    } on AppException {
      return false;
    }
  }

  /// Changes the loaded items after an action, without loading them again.
  void change(List<T> Function(List<T> items) edit) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.withItems(edit(current.items)));
  }
}
