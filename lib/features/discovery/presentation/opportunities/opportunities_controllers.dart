import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/opportunity_repository.dart';
import 'package:we_can/features/discovery/domain/own_opportunity.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Which opportunities to load. A null area means all of Nepal.
typedef OpportunitiesQuery = ({Area? area, OpportunityFilter filter});

/// Supplies what others are looking for, the newest first.
final opportunitiesProvider = AsyncNotifierProvider.autoDispose
    .family<
      OpportunitiesController,
      PagedItems<Opportunity>,
      OpportunitiesQuery
    >(OpportunitiesController.new, retry: (_, _) => null);

class OpportunitiesController extends PagedController<Opportunity> {
  OpportunitiesController(this.query);

  final OpportunitiesQuery query;

  @override
  Future<ListPage<Opportunity>> load(String? cursor) => ref
      .read(opportunityRepositoryProvider)
      .browse(area: query.area, filter: query.filter, cursor: cursor);

  @override
  PhotoLinks? photoOf(Opportunity item) => item.publisher.photo;

  @override
  String idOf(Opportunity item) => item.id;
}

/// The parts of "Yours", in their order.
enum OwnPart {
  made,
  applied,

  /// What is over, first what the person applied for.
  appliedEarlier,
  madeEarlier;

  bool get isEarlier => this == appliedEarlier || this == madeEarlier;
}

/// Something under "Yours", and the part it stands in.
typedef OwnRow = ({OwnPart part, OwnOpportunityEntry entry});

/// Supplies what the person made and applied for, as one list.
final ownOpportunitiesProvider =
    AsyncNotifierProvider.autoDispose<
      OwnOpportunitiesController,
      PagedItems<OwnRow>
    >(OwnOpportunitiesController.new, retry: (_, _) => null);

/// The backend has a list for each part. This one goes through them one
/// after another, so its cursor says which part it is in as well.
class OwnOpportunitiesController extends PagedController<OwnRow> {
  static const _between = ':';

  @override
  Future<ListPage<OwnRow>> load(String? cursor) async {
    final repository = ref.read(opportunityRepositoryProvider);
    var (index, inPart) = _read(cursor);
    while (true) {
      final part = OwnPart.values[index];
      final page = await _part(repository, part, inPart);
      final next = page.nextCursor;
      final isLast = index == OwnPart.values.length - 1;
      final rows = [for (final entry in page.items) (part: part, entry: entry)];
      final after = next != null
          ? '$index$_between$next'
          : isLast
          ? null
          : '${index + 1}$_between';
      // An empty part is passed over at once.
      if (rows.isNotEmpty || after == null) {
        return ListPage(rows, nextCursor: after);
      }
      (index, inPart) = _read(after);
    }
  }

  static (int, String?) _read(String? cursor) {
    if (cursor == null) return (0, null);
    final split = cursor.indexOf(_between);
    final inPart = cursor.substring(split + 1);
    return (
      int.parse(cursor.substring(0, split)),
      inPart.isEmpty ? null : inPart,
    );
  }

  static Future<ListPage<OwnOpportunityEntry>> _part(
    OpportunityRepository repository,
    OwnPart part,
    String? cursor,
  ) => switch (part) {
    OwnPart.made => repository.own(cursor: cursor),
    OwnPart.applied => repository.sent(cursor: cursor),
    OwnPart.appliedEarlier => repository.sent(
      period: PlanPeriod.past,
      cursor: cursor,
    ),
    OwnPart.madeEarlier => repository.own(
      period: PlanPeriod.past,
      cursor: cursor,
    ),
  };

  @override
  PhotoLinks? photoOf(OwnRow item) => null;

  @override
  String idOf(OwnRow item) => switch (item.entry) {
    OwnOpportunity(:final id) => 'made-$id',
    SentApplication(:final id) => 'applied-$id',
  };
}
