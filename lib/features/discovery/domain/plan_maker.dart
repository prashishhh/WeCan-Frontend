import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';

/// How many plans of one kind the person can still make now.
final class PlanAllowance {
  const PlanAllowance({
    required this.left,
    this.nextAt,
    this.needsCheck = false,
  });

  final int left;

  /// When the next one is possible, while none is left.
  final DateTime? nextAt;

  /// Whether staff look at the next event before others see it.
  final bool needsCheck;
}

/// The allowance of each kind. Null while that kind is switched off.
typedef PlanAllowances = ({PlanAllowance? activities, PlanAllowance? events});

/// Makes the person's own plans.
///
/// Failures are thrown as `AppException` with the backend's code, and with
/// the name of the field for a value it refused.
abstract interface class PlanMaker {
  Future<PlanAllowances> allowances();

  /// Saves [form] as a draft that only the person sees, and returns its id.
  /// Sending the same `clientId` again returns the first draft and saves
  /// nothing.
  Future<String> create(PlanForm form);

  /// Saves every answer of [form] in the plan [id]. Returns whether the team
  /// looks at a part of it first, which only happens with a published event.
  Future<bool> update(String id, PlanForm form);

  /// The answers of the person's own plan [id], so that they can change
  /// them. A change the team is still looking at is among them.
  Future<PlanForm> answers(PlanType type, String id);

  /// Lets others see it. Returns `waitingForCheck` when staff look at it
  /// first. Publishing again gives the same answer.
  Future<PlanStatus> publish(PlanType type, String id);

  /// Cancels the plan [id], which cannot be undone. A draft is given up this
  /// way: it leaves every list, and nobody is told.
  Future<void> cancel(PlanType type, String id);
}

/// Saves [form], and makes a draft of it when there is none yet. Returns the
/// form with the id of its draft.
///
/// [onSending] hears about the form before it is sent. When the answer gets
/// lost, the kept form then knows that a draft may exist already: the next
/// try finds that draft, and writes any later answers into it.
Future<PlanForm> savePlan(
  PlanMaker maker,
  PlanForm form, {
  required void Function(PlanForm form) onSending,
}) async {
  if (form.savedId case final id?) {
    if (form.isChanged) await maker.update(id, form);
    return form.saved(id);
  }
  final mayExist = form.wasSent;
  onSending(form.sent());
  final id = await maker.create(form);
  // An earlier try may have saved older answers.
  if (mayExist) await maker.update(id, form);
  return form.saved(id);
}
