import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';

/// Which of the person's plans a list holds.
enum PlanPeriod {
  /// Coming and running ones, drafts, invitations and requests that wait.
  current,

  /// Those that are over or were cancelled.
  past,
}

/// Reads the activities and events the person hosts, joined or was asked
/// to.
///
/// Failures are thrown as `AppException`. A kind that is switched off
/// answers as not found.
abstract interface class PlanRepository {
  /// One page of the person's plans of [type]: the soonest first, and past
  /// ones the latest first.
  Future<ListPage<OwnPlan>> plans(
    PlanType type, {
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  });

  /// One page of the current activities that wait for the person's answer.
  /// Events never do.
  Future<ListPage<OwnPlan>> toAnswer({String? cursor});
}
