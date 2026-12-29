import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_plan.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Keeps new plans in memory. The first event is checked by the team, as
/// on the backend, and nobody ever finishes that check in the demo.
final class DemoPlanMaker implements PlanMaker {
  DemoPlanMaker(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;

  static const _activitiesADay = 5;
  static const _eventsADay = 3;

  static final _contact = RegExp(r'\d{7,}|@|https?:|www\.');

  /// How many were made. One that was given up still counts.
  final _made = {for (final type in PlanType.values) type: 0};

  PlanAllowance _allowance(PlanType type, int aDay) {
    final left = aDay - _made[type]!;
    return PlanAllowance(
      left: left,
      nextAt: left > 0 ? null : _discovery.clock().add(const Duration(days: 1)),
      needsCheck: type == PlanType.event,
    );
  }

  @override
  Future<PlanAllowances> allowances() async {
    await Future<void>.delayed(_discovery.delay);
    return (
      activities: _allowance(PlanType.activity, _activitiesADay),
      events: _allowance(PlanType.event, _eventsADay),
    );
  }

  /// Refuses what the backend would refuse in the words.
  void _check(PlanForm form) {
    if (_discovery.isNewcomer) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 409,
        code: 'profile_incomplete',
      );
    }
    for (final (field, text) in [
      ('title', form.title),
      ('description', form.description),
      (
        form.type == PlanType.activity ? 'meetingPlace' : 'venue',
        form.placeText,
      ),
      ('costNote', form.costNote),
    ]) {
      if (!_contact.hasMatch(text)) continue;
      throw AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'contact_details_not_allowed',
        field: field,
      );
    }
  }

  @override
  Future<String> create(PlanForm form) async {
    await Future<void>.delayed(_discovery.delay);
    final id = 'made-${form.clientId}';
    if (_state.made.containsKey(id)) return id;
    _check(form);
    _state.made[id] = DemoPlan(form);
    _made.update(form.type, (made) => made + 1);
    return id;
  }

  @override
  Future<bool> update(String id, PlanForm form) async {
    await Future<void>.delayed(_discovery.delay);
    _check(form);
    final plan = _find(id);
    if (plan.status == PlanStatus.waitingForCheck) {
      throw _refuse('waiting_for_check');
    }
    if (form.type == PlanType.activity &&
        form.capacity <=
            DemoGroups(_discovery).count(id, MemberStatus.accepted)) {
      throw _refuse('capacity_below_members');
    }
    if (form.capacity < plan.guests.length) {
      throw _refuse('capacity_below_registered');
    }
    final waits =
        form.type == PlanType.event &&
        plan.status == PlanStatus.published &&
        _needsCheck(plan.form, form);
    plan
      ..change = waits ? form : null
      ..form = waits
          ? plan.form.copyWith(
              startsAt: form.startsAt,
              endsAt: form.endsAt,
              capacity: form.capacity,
              registrationEndsAt: (value: form.registrationEndsAt),
            )
          : form;
    return waits;
  }

  static AppException _refuse(String code) =>
      AppException(AppFailure.validation, statusCode: 409, code: code);

  /// Whether the team looks at what is different in a public event.
  static bool _needsCheck(PlanForm before, PlanForm after) =>
      before.title != after.title ||
      before.description != after.description ||
      before.category != after.category ||
      before.area?.code != after.area?.code ||
      before.placeText != after.placeText ||
      before.onlineLink != after.onlineLink;

  /// The plan [id], or the backend's answer when there is none.
  DemoPlan _find(String id) =>
      _state.made[id] ??
      (throw const AppException(
        AppFailure.notFound,
        statusCode: 404,
        code: 'not_found',
      ));

  @override
  Future<PlanForm> answers(PlanType type, String id) async {
    await Future<void>.delayed(_discovery.delay);
    final plan = _find(id);
    return (plan.change ?? plan.form).saved(
      id,
      isPublished: plan.status == PlanStatus.published,
    );
  }

  @override
  Future<void> cancel(PlanType type, String id) async {
    await Future<void>.delayed(_discovery.delay);
    final plan = _find(id);
    if (plan.status == PlanStatus.draft) {
      _state.made.remove(id);
    } else {
      plan.status = PlanStatus.cancelled;
    }
  }

  @override
  Future<PlanStatus> publish(PlanType type, String id) async {
    await Future<void>.delayed(_discovery.delay);
    final plan = _find(id);
    if (!plan.form.startsAt.isAfter(_discovery.clock())) {
      throw const AppException(
        AppFailure.validation,
        statusCode: 409,
        code: 'already_started',
      );
    }
    plan.refusal = null;
    return plan.status = switch (type) {
      PlanType.activity => PlanStatus.published,
      PlanType.event => PlanStatus.waitingForCheck,
    };
  }
}
