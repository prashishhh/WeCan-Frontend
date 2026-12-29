import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_form_store.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// The answers of the person's own opportunity, to change them.
final opportunityAnswersProvider = FutureProvider.autoDispose
    .family<OpportunityForm, String>(
      (ref, id) => ref.watch(opportunityPublisherProvider).answers(id),
      retry: (_, _) => null,
    );

/// Looks after the half-finished opportunity on the phone.
final keptOpportunityProvider = Provider<KeptOpportunity>(
  (ref) => KeptOpportunity(ref.watch(opportunityFormStoreProvider)),
);

class KeptOpportunity {
  const KeptOpportunity(this._store);

  final OpportunityFormStore? _store;

  /// Forgets it when it is about the draft [id]. That draft was finished or
  /// changed elsewhere, so going on from the phone would undo it.
  Future<void> forget(String id) async {
    if ((await _store?.read())?.savedId == id) await _store?.clear();
  }
}
