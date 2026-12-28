import 'package:we_can/features/discovery/domain/plan_form.dart';

/// Keeps one half-finished plan on the phone, so that nothing is lost when
/// the app closes. Failures of the storage are swallowed: the form then
/// only lives as long as its page.
abstract interface class PlanFormStore {
  /// The kept plan, or null when there is none that can be read.
  Future<PlanForm?> read();

  Future<void> save(PlanForm form);

  /// Forgets it, once it is finished or the person signs out.
  Future<void> clear();
}
