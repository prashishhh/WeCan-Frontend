import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/welcome/domain/welcome_repository.dart';

/// Supplies the welcome repository. The app connects the real
/// implementation at startup; tests supply a fake.
final welcomeRepositoryProvider = Provider<WelcomeRepository>(
  (ref) => throw StateError('WelcomeRepository must be supplied by the app.'),
);

/// Reports whether this device should skip Get Started.
///
/// A storage failure counts as "not seen": showing Get Started once more is
/// harmless, while failing the launch is not.
final getStartedSeenProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(welcomeRepositoryProvider).hasSeenGetStarted();
  } on Exception {
    return false;
  }
});
