import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

/// Supplies the state of the Agreements step.
final agreementsControllerProvider =
    NotifierProvider.autoDispose<AgreementsController, AgreementsState>(
      AgreementsController.new,
    );

/// Why loading or saving the agreements failed.
enum AgreementsProblem {
  /// A newer version was published; the list was reloaded.
  outdated,

  /// The documents are not published yet.
  unavailable,

  /// Too many requests.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

final class AgreementsState {
  const AgreementsState({
    this.loading = true,
    this.documents = const [],
    this.checked = const {},
    this.saving = false,
    this.problem,
    this.nextStep,
    this.detour,
  });

  final bool loading;
  final List<RegistrationDocument> documents;

  /// The ids of the documents the person ticked.
  final Set<String> checked;
  final bool saving;
  final AgreementsProblem? problem;

  /// Set once saved, normally `complete`.
  final String? nextStep;
  final RegistrationDetour? detour;

  /// Continue needs every required document ticked.
  bool get canContinue =>
      !loading &&
      !saving &&
      documents.isNotEmpty &&
      documents.where((d) => d.required).every((d) => checked.contains(d.id));

  AgreementsState copyWith({
    bool? loading,
    List<RegistrationDocument>? documents,
    Set<String>? checked,
    bool? saving,
    AgreementsProblem? problem,
    bool clearProblem = false,
    String? nextStep,
    RegistrationDetour? detour,
  }) => AgreementsState(
    loading: loading ?? this.loading,
    documents: documents ?? this.documents,
    checked: checked ?? this.checked,
    saving: saving ?? this.saving,
    problem: clearProblem ? null : problem ?? this.problem,
    nextStep: nextStep ?? this.nextStep,
    detour: detour ?? this.detour,
  );
}

/// Loads the current policy documents and saves the person's decisions.
/// Nothing is ticked for them.
final class AgreementsController extends Notifier<AgreementsState> {
  @override
  AgreementsState build() {
    Future.microtask(load);
    return const AgreementsState();
  }

  /// Reads the documents again, keeping ticks only for versions that did
  /// not change.
  Future<void> load({AgreementsProblem? reason}) async {
    state = state.copyWith(
      loading: true,
      problem: reason,
      clearProblem: reason == null,
    );
    try {
      final documents = await ref
          .read(registrationRepositoryProvider)
          .registrationDocuments();
      if (!ref.mounted) return;
      final ids = {for (final d in documents) d.id};
      state = state.copyWith(
        loading: false,
        documents: documents,
        checked: state.checked.intersection(ids),
        problem: documents.where((d) => d.required).isEmpty
            ? AgreementsProblem.unavailable
            : reason,
        clearProblem: reason == null,
      );
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(loading: false);
      _fail(error);
    }
  }

  void toggle(RegistrationDocument document) {
    final checked = {...state.checked};
    if (!checked.remove(document.id)) checked.add(document.id);
    state = state.copyWith(checked: checked, clearProblem: true);
  }

  /// Sends every decision: required documents with their required answer,
  /// marketing as accept or decline.
  Future<void> save() async {
    if (!state.canContinue) return;
    final decisions = [
      for (final document in state.documents)
        if (document.requiredAction case final action?)
          ConsentDecision(document, action)
        else
          ConsentDecision(
            document,
            state.checked.contains(document.id)
                ? ConsentAction.accept
                : ConsentAction.decline,
          ),
    ];
    state = state.copyWith(saving: true, clearProblem: true);
    try {
      final next = await ref
          .read(registrationRepositoryProvider)
          .saveConsents(decisions);
      if (!ref.mounted) return;
      state = state.copyWith(saving: false, nextStep: next);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(saving: false);
      if (error.code == 'consent_outdated' ||
          error.code == 'invalid_input' ||
          error.failure == AppFailure.validation) {
        // A version changed under the person; show the new list.
        await load(reason: AgreementsProblem.outdated);
        return;
      }
      _fail(error);
    }
  }

  void _fail(AppException error) {
    final detour = switch (error) {
      AppException(failure: AppFailure.unauthorized) =>
        RegistrationDetour.sessionExpired,
      AppException(code: 'step_required') => RegistrationDetour.personalDetails,
      _ => null,
    };
    if (detour != null) {
      state = state.copyWith(detour: detour);
      return;
    }
    state = state.copyWith(
      problem: switch (error) {
        AppException(code: 'consent_unavailable') =>
          AgreementsProblem.unavailable,
        AppException(failure: AppFailure.rateLimited) =>
          AgreementsProblem.tooManyRequests,
        _ => AgreementsProblem.connection,
      },
    );
  }
}
