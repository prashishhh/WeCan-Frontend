/// The part of a long list that is loaded so far.
final class PagedItems<T> {
  const PagedItems({
    required this.items,
    this.nextCursor,
    this.isLoadingMore = false,
    this.moreFailed = false,
  });

  final List<T> items;

  /// Null once everything is loaded.
  final String? nextCursor;
  final bool isLoadingMore;

  /// The next page did not load. It is asked for again only when the person
  /// wants that.
  final bool moreFailed;

  PagedItems<T> withItems(List<T> items) => PagedItems(
    items: items,
    nextCursor: nextCursor,
    isLoadingMore: isLoadingMore,
    moreFailed: moreFailed,
  );
}
