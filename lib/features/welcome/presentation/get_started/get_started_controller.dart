import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/welcome/presentation/welcome_providers.dart';

/// Completes Get Started. Its state is true while completing, so a second
/// tap on Continue does nothing.
final getStartedControllerProvider =
    NotifierProvider.autoDispose<GetStartedController, bool>(
      GetStartedController.new,
    );

/// Records that Get Started was completed on this device.
class GetStartedController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Records completion and reports whether the caller should move on.
  ///
  /// Returns false while an earlier call is still running. A failure to
  /// save still moves on: the only cost is seeing Get Started once more.
  Future<bool> complete() async {
    if (state) return false;
    state = true;
    try {
      await ref.read(welcomeRepositoryProvider).markGetStartedSeen();
    } on Exception {
      // Deliberately ignored; see above. Nothing personal is involved.
    }
    if (ref.mounted) state = false;
    return true;
  }
}
