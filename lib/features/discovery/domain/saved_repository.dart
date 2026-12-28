import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';

/// Reads what the person saved. Saving and removing belong to the item, see
/// `ItemRepository.setSaved`.
///
/// Failures are thrown as `AppException`.
abstract interface class SavedRepository {
  /// One page, the last saved first. Null for [type] means every type.
  Future<ListPage<SavedItem>> saved({ItemType? type, String? cursor});
}
