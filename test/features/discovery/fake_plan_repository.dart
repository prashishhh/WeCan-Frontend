import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';

/// Answers at once with what a test puts in it.
final class FakePlanRepository implements PlanRepository {
  final current = <PlanType, List<OwnPlan>>{};
  final past = <PlanType, List<OwnPlan>>{};

  /// The pages of plans to answer, one after the other.
  List<List<OwnPlan>> answers = [[]];

  /// What goes wrong with the lists of a kind.
  final failures = <PlanType, AppException>{};
  AppException? answersFailure;

  @override
  Future<ListPage<OwnPlan>> plans(
    PlanType type, {
    PlanPeriod period = PlanPeriod.current,
    String? cursor,
  }) async {
    if (failures[type] case final failure?) throw failure;
    return ListPage(
      (period == PlanPeriod.past ? past : current)[type] ?? const [],
    );
  }

  @override
  Future<ListPage<OwnPlan>> toAnswer({String? cursor}) async {
    if (answersFailure case final failure?) throw failure;
    final page = cursor == null ? 0 : int.parse(cursor);
    return ListPage(
      answers[page],
      nextCursor: page + 1 < answers.length ? '${page + 1}' : null,
    );
  }
}
