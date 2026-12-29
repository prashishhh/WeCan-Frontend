import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/list_repository.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';

/// Answers at once with what a test puts in it.
final class FakeListRepository implements ListRepository {
  List<DiscoveryItem> items = [];
  List<OwnEntry> entries = [];
  List<Choice> choices = [];
  AppException? failure;

  /// Fails only when a later page is asked for.
  AppException? moreFailure;
  AppException? ownFailure;

  /// The area and cursor of each call.
  final asked = <(Area?, String?)>[];

  /// The category and days of each call.
  final filters = <(String?, PlanDays)>[];

  /// What each call searched for.
  final texts = <String?>[];

  @override
  Future<ListPage<DiscoveryItem>> browse(
    ItemType type, {
    Area? area,
    String? category,
    PlanDays days = PlanDays.any,
    String? text,
    String? cursor,
  }) async {
    texts.add(text);
    filters.add((category, days));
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
  Future<List<DiscoveryItem>> plansOf(String communityId) async {
    if (failure case final failure?) throw failure;
    return items;
  }

  @override
  Future<List<Choice>> categories(ItemType type) async => choices;

  @override
  Future<List<OwnEntry>> own(ItemType type) async {
    if (ownFailure case final failure?) throw failure;
    return entries;
  }
}
