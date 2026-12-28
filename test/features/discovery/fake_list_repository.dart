import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';

/// Answers at once with what a test puts in it.
final class FakeListRepository implements ListRepository {
  List<DiscoveryItem> items = [];
  List<OwnEntry> entries = [];
  AppException? failure;

  /// Fails only when a later page is asked for.
  AppException? moreFailure;
  AppException? ownFailure;

  /// The area and cursor of each call.
  final asked = <(Area?, String?)>[];

  @override
  Future<ListPage<DiscoveryItem>> browse(
    ItemType type, {
    Area? area,
    String? cursor,
  }) async {
    asked.add((area, cursor));
    if (failure case final failure?) throw failure;
    if (cursor != null) {
      if (moreFailure case final failure?) throw failure;
    }
    final start = int.parse(cursor ?? '0');
    final end = start + ListPage.size;
    return ListPage(
      items.skip(start).take(ListPage.size).toList(),
      nextCursor: end < items.length ? '$end' : null,
    );
  }

  @override
  Future<List<OwnEntry>> own(ItemType type) async {
    if (ownFailure case final failure?) throw failure;
    return entries;
  }
}
