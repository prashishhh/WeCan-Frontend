import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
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

  /// A newer version of an agreement was published.
  agreementsChanged,

  /// Too many requests.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

final class CreatePasswordState {
  const CreatePasswordState({
    this.creating = false,
    this.problem,
    this.created = false,
    this.detour,
  });

  final bool creating;
  final CreatePasswordProblem? problem;

  /// True once the account exists.
  final bool created;
  final RegistrationDetour? detour;
}

/// Creates the account. The password goes straight to the repository and
/// is never kept in state or logged.
final class CreatePasswordController extends Notifier<CreatePasswordState> {
  @override
  CreatePasswordState build() => const CreatePasswordState();

  Future<void> create(String password) async {
    if (state.creating) return;
    if (!PasswordRules.hasValidLength(password)) {
      state = const CreatePasswordState(problem: CreatePasswordProblem.length);
      return;
    }
    state = const CreatePasswordState(creating: true);
    try {
      await ref
          .read(registrationRepositoryProvider)
          .completeRegistration(password);
      if (!ref.mounted) return;
      state = const CreatePasswordState(created: true);
    } on AppException catch (error) {
      if (!ref.mounted) return;
      final detour = switch (error) {
        AppException(failure: AppFailure.unauthorized) =>
          RegistrationDetour.sessionExpired,
        AppException(code: 'step_required') =>
          RegistrationDetour.personalDetails,
        AppException(code: 'username_unavailable') =>
          RegistrationDetour.username,
        AppException(code: 'identity_conflict') =>
          RegistrationDetour.accountExists,
        AppException(code: 'review_required') =>
          RegistrationDetour.reviewRequired,
        _ => null,
      };
      if (detour != null) {
        state = CreatePasswordState(detour: detour);
        return;
      }
      state = CreatePasswordState(
        problem: switch (error) {
          AppException(code: 'password_too_short' || 'password_too_long') =>
            CreatePasswordProblem.length,
          AppException(code: 'password_blocked') =>
            CreatePasswordProblem.tooCommon,
          AppException(code: 'consent_outdated') =>
            CreatePasswordProblem.agreementsChanged,
          AppException(failure: AppFailure.rateLimited) =>
            CreatePasswordProblem.tooManyRequests,
          _ => CreatePasswordProblem.connection,
        },
      );
    }
  }

  /// Hides the last problem once the password is edited.
  void clearProblem() {
    if (state.problem != null) state = const CreatePasswordState();
  }
}
