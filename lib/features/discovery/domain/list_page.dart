/// One page of a long list. [nextCursor] asks for the page after it and is
/// null on the last one. The app never reads what a cursor contains.
final class ListPage<T> {
  const ListPage(this.items, {this.nextCursor});

  /// How many items the app asks for at a time.
  static const size = 20;

  final List<T> items;
  final String? nextCursor;
}
