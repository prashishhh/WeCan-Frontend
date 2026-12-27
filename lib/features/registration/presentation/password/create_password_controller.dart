import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/domain/sign_up_review.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

/// Supplies the state of the Create password step.
final createPasswordControllerProvider =
    NotifierProvider.autoDispose<CreatePasswordController, CreatePasswordState>(
      CreatePasswordController.new,
    );

/// Why creating the account failed.
enum CreatePasswordProblem {
  /// Under 15 or over 128 characters.
  length,

  /// On the server's list of common passwords.
  tooCommon,

  /// A newer version of the Terms or Privacy Policy was published and has
  /// been loaded; creating again accepts the new version.
  agreementsChanged,

  /// The Terms and Privacy Policy are not published yet.
  agreementsUnavailable,

  /// Too many requests.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

final class CreatePasswordState {
  const CreatePasswordState({
    this.documents = const [],
    this.marketing = false,
    this.creating = false,
    this.problem,
    this.created = false,
    this.detour,
  });

  /// The current policy documents, empty until loaded.
  final List<RegistrationDocument> documents;

  /// Whether the person opted in to marketing email. Off by default.
  final bool marketing;
  final bool creating;
  final CreatePasswordProblem? problem;

  /// True once the account exists.
  final bool created;
  final RegistrationDetour? detour;

  /// The document of [type], when one is published.
  RegistrationDocument? document(DocumentType type) {
    for (final document in documents) {
      if (document.type == type) return document;
    }
    return null;
  }

  /// Whether an optional marketing opt-in is offered.
  bool get offersMarketing =>
      documents.any((d) => d.type == DocumentType.marketing && !d.required);

  CreatePasswordState copyWith({
    List<RegistrationDocument>? documents,
    bool? marketing,
    bool? creating,
    CreatePasswordProblem? problem,
    bool clearProblem = false,
    bool? created,
    RegistrationDetour? detour,
  }) => CreatePasswordState(
    documents: documents ?? this.documents,
    marketing: marketing ?? this.marketing,
    creating: creating ?? this.creating,
    problem: clearProblem ? null : problem ?? this.problem,
    created: created ?? this.created,
    detour: detour ?? this.detour,
  );
}

/// Records the agreements and creates the account.
///
/// Tapping Create account accepts the Terms of Service and acknowledges the
/// Privacy Policy shown on the page; marketing is sent as accept or decline
/// from the opt-in. The password goes straight to the repository and is
/// never kept in state or logged.
final class CreatePasswordController extends Notifier<CreatePasswordState> {
  @override
  CreatePasswordState build() {
    // Loaded early so the links point at the exact versions; a failure
    // here stays quiet and Create account tries again.
    Future.microtask(() => _loadDocuments(quiet: true));
    return const CreatePasswordState();
  }

  void toggleMarketing() => state = state.copyWith(marketing: !state.marketing);

  /// Creates the account with [password], or without one when the sign-up
  /// started with Apple or Google.
  Future<void> create({String? password}) async {
    if (state.creating) return;
    if (password != null && !PasswordRules.hasValidLength(password)) {
      state = state.copyWith(problem: CreatePasswordProblem.length);
      return;
    }
    // A fresh state, so an earlier problem or detour does not linger.
    state = CreatePasswordState(
      documents: state.documents,
      marketing: state.marketing,
      creating: true,
    );
    final repository = ref.read(registrationRepositoryProvider);
    try {
      if (state.documents.isEmpty && !await _loadDocuments()) return;
      if (!state.documents.any((d) => d.required)) {
        _finish(CreatePasswordProblem.agreementsUnavailable);
        return;
      }
      await repository.saveConsents(_decisions());
      if (!ref.mounted) return;
      await repository.completeRegistration(password: password);
      if (!ref.mounted) return;
      state = state.copyWith(creating: false, created: true);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      if (error.code == 'consent_outdated' ||
          error.failure == AppFailure.validation &&
              !(error.code?.startsWith('password_') ?? false)) {
        // A version changed under the person; load the new one so the
        // next tap accepts it.
        state = state.copyWith(documents: const []);
        if (await _loadDocuments()) {
          _finish(CreatePasswordProblem.agreementsChanged);
        }
        return;
      }
      _fail(error);
    }
  }

  /// Hides the last problem once the password is edited.
  void clearProblem() {
    if (state.problem != null) state = state.copyWith(clearProblem: true);
  }

  /// Required documents get their required answer; marketing follows the
  /// opt-in.
  List<ConsentDecision> _decisions() => [
    for (final document in state.documents)
      ConsentDecision(
        document,
        document.requiredAction ??
            (state.marketing ? ConsentAction.accept : ConsentAction.decline),
      ),
  ];

  /// Reads the current documents. Returns false when that failed; the
  /// failure is shown unless [quiet], though an expired session always
  /// leaves the step.
  Future<bool> _loadDocuments({bool quiet = false}) async {
    try {
      final progress = await ref
          .read(registrationRepositoryProvider)
          .progress();
      if (!ref.mounted) return false;
      state = state.copyWith(documents: progress.documents);
      return true;
    } on AppException catch (error) {
      if (!ref.mounted) return false;
      if (!quiet || error.failure == AppFailure.unauthorized) _fail(error);
      return false;
    }
  }

  void _finish(CreatePasswordProblem problem) =>
      state = state.copyWith(creating: false, problem: problem);

  void _fail(AppException error) {
    final detour = switch (error) {
      AppException(failure: AppFailure.unauthorized) =>
        RegistrationDetour.sessionExpired,
      AppException(code: 'step_required') => RegistrationDetour.personalDetails,
      AppException(code: 'username_unavailable') => RegistrationDetour.username,
      AppException(code: 'identity_conflict') =>
        RegistrationDetour.accountExists,
      AppException(code: 'review_required') => switch (SignUpReviewStatus.parse(
        error.reviewStatus,
      )) {
        SignUpReviewStatus.notRequested => RegistrationDetour.reviewRequired,
        SignUpReviewStatus.waiting => RegistrationDetour.reviewWaiting,
        SignUpReviewStatus.refused => RegistrationDetour.reviewRefused,
      },
      _ => null,
    };
    if (detour != null) {
      state = state.copyWith(creating: false, detour: detour);
      return;
    }
    _finish(switch (error) {
      AppException(code: 'password_too_short' || 'password_too_long') =>
        CreatePasswordProblem.length,
      AppException(code: 'password_blocked') => CreatePasswordProblem.tooCommon,
      AppException(code: 'consent_unavailable') =>
        CreatePasswordProblem.agreementsUnavailable,
      AppException(failure: AppFailure.rateLimited) =>
        CreatePasswordProblem.tooManyRequests,
      _ => CreatePasswordProblem.connection,
    });
  }
}
