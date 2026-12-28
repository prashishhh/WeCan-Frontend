import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Something the person saved to find it again. Only they know about it.
///
/// The backend keeps which thing was saved and never a copy of it, so
/// everything but [ref] is as it is now.
final class SavedItem {
  const SavedItem({
    required this.ref,
    required String this.title,
    this.areaName,
    this.startsAt,
    this.category,
    this.picture,
  });

  /// It was cancelled, hidden or made private. Nobody is told which, and
  /// all that can be done is to remove it.
  const SavedItem.gone(this.ref)
    : title = null,
      areaName = null,
      startsAt = null,
      category = null,
      picture = null;

  final ItemRef ref;
  final String? title;
  final String? areaName;

  /// Only activities and events have a start.
  final DateTime? startsAt;
  final Choice? category;

  /// Its cover, or the host's photo for an activity.
  final PhotoLinks? picture;

  bool get isAvailable => title != null;
}
