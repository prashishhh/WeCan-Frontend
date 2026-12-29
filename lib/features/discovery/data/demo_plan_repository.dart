import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// Lists the sample plans of [DemoOwnPlans]. All fit on one page.
final class DemoPlanRepository implements PlanRepository {
  DemoPlanRepository(this._discovery) : _plans = DemoOwnPlans(_discovery);

  final DemoDiscoveryRepository _discovery;
  final DemoOwnPlans _plans;

  @override
  Future<ListPage<OwnPlan>> plans(
    PlanType type, {
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) async {
    await Future<void>.delayed(_discovery.delay);
    return ListPage(_plans.of(type, period));
  }

  @override
  Future<ListPage<OwnPlan>> toAnswer({String? cursor}) async {
    await Future<void>.delayed(_discovery.delay);
    return ListPage([
      for (final plan in _plans.of(PlanType.activity, PlanPeriod.current))
        if (plan.needsAnswer) plan,
    ]);
  }
}
