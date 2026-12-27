import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';

/// What the server has saved of a sign-up that is not finished yet.
final class RegistrationProgress {
  const RegistrationProgress({
    required this.nextStep,
    this.details,
    this.username,
    this.documents = const [],
  });

  /// The first unfinished step, such as `username`.
  final String nextStep;

  /// The details from About you, or null before they are saved.
  final PersonalDetails? details;

  /// The chosen username, or null before one is saved. It is not reserved.
  final String? username;

  /// The current policy documents to agree to.
  final List<RegistrationDocument> documents;

  /// Hides the private details if this object is ever printed.
  @override
  String toString() => 'RegistrationProgress($nextStep)';
}
