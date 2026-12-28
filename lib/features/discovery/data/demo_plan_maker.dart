import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';

/// Keeps new plans in memory. The first event is checked by the team, as
/// on the backend, and nobody ever finishes that check in the demo.
final class DemoPlanMaker implements PlanMaker {
  DemoPlanMaker(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;

  static const _activitiesADay = 5;
  static const _eventsADay = 3;

  static final _contact = RegExp(r'\d{7,}|@|https?:|www\.');

  int _made(PlanType type) =>
      _state.made.values.where((plan) => plan.form.type == type).length;

  PlanAllowance _allowance(PlanType type, int aDay) {
    final left = aDay - _made(type);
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
    _state.made[id] = (form: form, status: PlanStatus.draft);
    return id;
  }

  @override
  Future<void> update(String id, PlanForm form) async {
    await Future<void>.delayed(_discovery.delay);
    _check(form);
    _state.made[id] = (form: form, status: _state.made[id]!.status);
  }

  @override
  Future<PlanStatus> publish(PlanType type, String id) async {
    await Future<void>.delayed(_discovery.delay);
    final status = switch (type) {
      PlanType.activity => PlanStatus.published,
      PlanType.event => PlanStatus.waitingForCheck,
    };
    _state.made[id] = (form: _state.made[id]!.form, status: status);
    return status;
  }
}
