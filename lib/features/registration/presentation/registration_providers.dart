import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

/// Supplies the registration repository. The app connects the backend
/// implementation at startup; tests supply a fake.
final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) =>
      throw StateError('RegistrationRepository must be supplied by the app.'),
);

/// The email address or phone number this sign-up started with, kept in
/// memory only, so signing in afterwards can be prefilled with it.
final signUpContactProvider = NotifierProvider<SignUpContact, String?>(
  SignUpContact.new,
);

final class SignUpContact extends Notifier<String?> {
  @override
  String? build() => null;

  void remember(String destination) => state = destination;
}
