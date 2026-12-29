import 'package:we_can/features/discovery/domain/opportunity_form.dart';

/// Keeps one half-finished opportunity on the phone, so that nothing is lost
/// when the app closes. Failures of the storage are swallowed: the form then
/// only lives as long as its page.
abstract interface class OpportunityFormStore {
  /// The kept form, or null when there is none that can be read.
  Future<OpportunityForm?> read();

  Future<void> save(OpportunityForm form);

  /// Forgets it, once it is finished or the person signs out.
  Future<void> clear();
}
