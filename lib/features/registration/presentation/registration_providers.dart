import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

/// Supplies the registration repository. The app connects the backend
/// implementation at startup; tests supply a fake.
final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) =>
      throw StateError('RegistrationRepository must be supplied by the app.'),
);

/// What the server has saved of this sign-up, to fill in a step the person
/// returns to. A failure only leaves the fields empty.
final registrationProgressProvider =
    FutureProvider.autoDispose<RegistrationProgress>(
      (ref) => ref.watch(registrationRepositoryProvider).progress(),
      retry: (_, _) => null,
    );

/// How this sign-up began, kept in memory only.
final signUpOriginProvider =
    NotifierProvider<SignUpOriginNotifier, SignUpOrigin>(
      SignUpOriginNotifier.new,
    );

final class SignUpOrigin {
  const SignUpOrigin({this.contact, this.withProvider = false, this.provider});

  /// The email address or phone number it started with, so signing in
  /// afterwards can be prefilled with it.
  final String? contact;

  /// Whether it started with Apple or Google. Such an account has no
  /// password.
  final bool withProvider;

  /// Which of the two it was, when known, to sign in with it afterwards.
  final IdentityProvider? provider;
}

final class SignUpOriginNotifier extends Notifier<SignUpOrigin> {
  @override
  SignUpOrigin build() => const SignUpOrigin();

  void startedWithContact(String destination) =>
      state = SignUpOrigin(contact: destination);

  void startedWithProvider(IdentityProvider? provider) =>
      state = SignUpOrigin(withProvider: true, provider: provider);
}
