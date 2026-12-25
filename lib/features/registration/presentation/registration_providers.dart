import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/registration/domain/registration_repository.dart';

/// Supplies the registration repository. The app connects the backend
/// implementation at startup; tests supply a fake.
final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) =>
      throw StateError('RegistrationRepository must be supplied by the app.'),
);
