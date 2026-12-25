import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the saving state of the "About you" step.
final aboutYouControllerProvider =
    NotifierProvider.autoDispose<AboutYouController, AboutYouState>(
      AboutYouController.new,
    );

/// Why saving the details failed.
enum AboutYouProblem {
  /// The display name has a banned word or looks like the WeCan team.
  displayNameNotAllowed,

  /// The server could not use the input as sent.
  invalidInput,

  /// Too many requests; try again shortly.
  tooManyRequests,

  /// No connection or a server failure.
  connection,
}

/// Where saving led, for the screen to act on once.
sealed class AboutYouOutcome {
  const AboutYouOutcome();
}

/// Saved; continue with [nextStep], normally `username`.
final class AboutYouSaved extends AboutYouOutcome {
  const AboutYouSaved(this.nextStep);
  final String nextStep;
}

/// The registration token expired; verify again.
final class AboutYouSessionExpired extends AboutYouOutcome {
  const AboutYouSessionExpired();
}

/// The server found the person under 18 and closed the sign-up.
final class AboutYouIneligible extends AboutYouOutcome {
  const AboutYouIneligible();
}

final class AboutYouState {
  const AboutYouState({this.saving = false, this.problem, this.outcome});

  final bool saving;
  final AboutYouProblem? problem;
  final AboutYouOutcome? outcome;
}

/// Saves the personal details. The form itself, and its checks, live in
/// the screen; this only talks to the repository.
final class AboutYouController extends Notifier<AboutYouState> {
  @override
  AboutYouState build() => const AboutYouState();

  Future<void> save(PersonalDetails details) async {
    if (state.saving) return;
    state = const AboutYouState(saving: true);
    try {
      final next = await ref
          .read(registrationRepositoryProvider)
          .savePersonalDetails(details);
      if (!ref.mounted) return;
      state = AboutYouState(outcome: AboutYouSaved(next));
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = switch (error) {
        AppException(failure: AppFailure.unauthorized) => const AboutYouState(
          outcome: AboutYouSessionExpired(),
        ),
        AppException(code: 'age_ineligible') => const AboutYouState(
          outcome: AboutYouIneligible(),
        ),
        AppException(code: 'name_not_allowed') => const AboutYouState(
          problem: AboutYouProblem.displayNameNotAllowed,
        ),
        AppException(failure: AppFailure.validation) => const AboutYouState(
          problem: AboutYouProblem.invalidInput,
        ),
        AppException(failure: AppFailure.rateLimited) => const AboutYouState(
          problem: AboutYouProblem.tooManyRequests,
        ),
        _ => const AboutYouState(problem: AboutYouProblem.connection),
      };
    }
  }

  /// Hides the last problem once the person edits the form.
  void clearProblem() {
    if (state.problem != null) state = const AboutYouState();
  }
}
