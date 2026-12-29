import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_form_store.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';

/// Answers at once with what a test puts in it, and writes down each call.
final class FakePlanMaker implements PlanMaker {
  PlanAllowances left = (
    activities: const PlanAllowance(left: 5),
    events: const PlanAllowance(left: 3, needsCheck: true),
  );
  AppException? allowanceFailure;
  AppException? createFailure;
  AppException? publishFailure;
  PlanStatus published = PlanStatus.published;
  AppException? cancelFailure;
  AppException? answersFailure;

  /// The answers of a plan that is there already.
  PlanForm? existing;
  final calls = <String>[];

  /// What was sent last.
  PlanForm? sent;

  @override
  Future<PlanAllowances> allowances() async {
    if (allowanceFailure case final failure?) throw failure;
    return left;
  }

  @override
  Future<String> create(PlanForm form) async {
    calls.add('create ${form.clientId} ${form.title}');
    sent = form;
    if (createFailure case final failure?) throw failure;
    return 'plan';
  }

  AppException? updateFailure;

  /// Whether the team looks at a change first.
  bool changeWaits = false;

  @override
  Future<bool> update(String id, PlanForm form) async {
    calls.add('update $id ${form.title}');
    sent = form;
    if (updateFailure case final failure?) throw failure;
    return changeWaits;
  }

  @override
  Future<PlanStatus> publish(PlanType type, String id) async {
    calls.add('publish $id');
    if (publishFailure case final failure?) throw failure;
    return published;
  }

  @override
  Future<PlanForm> answers(PlanType type, String id) async {
    if (answersFailure case final failure?) throw failure;
    return existing!.saved(id);
  }

  @override
  Future<void> cancel(PlanType type, String id) async {
    calls.add('cancel $id');
    if (cancelFailure case final failure?) throw failure;
  }
}

/// Keeps the plan in memory.
final class FakePlanFormStore implements PlanFormStore {
  PlanForm? kept;

  @override
  Future<PlanForm?> read() async => kept;

  @override
  Future<void> save(PlanForm form) async => kept = form;

  @override
  Future<void> clear() async => kept = null;
}
