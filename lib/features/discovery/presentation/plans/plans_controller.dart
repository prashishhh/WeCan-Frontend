import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Which of the person's plans to load.
typedef PlansQuery = ({PlanType type, PlanPeriod period});

/// Supplies the person's activities or events, coming or past.
final plansProvider = AsyncNotifierProvider.autoDispose
    .family<PlansController, PagedItems<OwnPlan>, PlansQuery>(
      PlansController.new,
      retry: (_, _) => null,
    );

class PlansController extends _PlanList {
  PlansController(this.query);

  final PlansQuery query;

  @override
  Future<ListPage<OwnPlan>> load(String? cursor) => ref
      .read(planRepositoryProvider)
      .plans(query.type, period: query.period, cursor: cursor);
}

/// The plan the list should bring into view: a draft that was just saved.
final planToShowProvider = NotifierProvider<PlanToShow, ItemRef?>(
  PlanToShow.new,
);

class PlanToShow extends Notifier<ItemRef?> {
  @override
  ItemRef? build() => null;

  void show(ItemRef plan) => state = plan;

  void done() => state = null;
}

/// Supplies the activities that wait for the person's answer. They lead the
/// list, wherever their day is.
final plansToAnswerProvider =
    AsyncNotifierProvider.autoDispose<
      PlansToAnswerController,
      PagedItems<OwnPlan>
    >(PlansToAnswerController.new, retry: (_, _) => null);

class PlansToAnswerController extends _PlanList {
  @override
  Future<ListPage<OwnPlan>> load(String? cursor) =>
      ref.read(planRepositoryProvider).toAnswer(cursor: cursor);
}

abstract class _PlanList extends PagedController<OwnPlan> {
  @override
  PhotoLinks? photoOf(OwnPlan item) => item.cover ?? item.hostPhoto;

  @override
  String idOf(OwnPlan item) => item.id;
}
