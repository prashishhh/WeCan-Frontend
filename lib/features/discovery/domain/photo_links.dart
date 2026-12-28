/// The two sizes the backend keeps of a picture, as signed links. They work
/// until [expiresAt], about an hour, so they are never stored; the data is
/// loaded again instead.
final class PhotoLinks {
  const PhotoLinks({
    required this.small,
    required this.large,
    required this.expiresAt,
  });

  /// For cards, faces and thumbnails.
  final String small;

  /// For the page of one thing, and the one card that fills the screen.
  final String large;
  final DateTime expiresAt;
}
