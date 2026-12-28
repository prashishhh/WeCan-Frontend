import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';

/// Reads the whole lists behind the rows of the home page.
///
/// Failures are thrown as `AppException`. A list whose feature is switched
/// off answers as not found.
abstract interface class ListRepository {
  /// One page of [type], in the backend's order: activities and events the
  /// soonest first, places by name, the others the newest first.
  ///
  /// Without an [area] the list covers all of Nepal; unlike the home page,
  /// a list does not fall back on the saved area.
  Future<ListPage<DiscoveryItem>> browse(
    ItemType type, {
    Area? area,
    String? cursor,
  });

  /// The communities the person belongs to, or the opportunities whose
  /// answer they wait for, wherever these are. The newest first and at most
  /// one page; an application whose listing cannot be opened any more is
  /// left out. Empty for every other [type].
  Future<List<OwnEntry>> own(ItemType type);
}
