import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/users/domain/account_names_repository.dart';
import 'package:we_can/features/users/presentation/names/names_text.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

/// Saves a name, the same way for both of them.
mixin NameSaver<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool isSaving = false;

  void endSession();
  void close();

  void say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Sends the change and closes the page with the message [done]. Returns
  /// a refusal that is about the name itself.
  Future<AppException?> saveName(
    Future<void> Function(AccountNamesRepository names) send, {
    required String done,
  }) async {
    if (isSaving) return null;
    setState(() => isSaving = true);
    AppException? refusal;
    try {
      await send(ref.read(accountNamesRepositoryProvider));
    } on AppException catch (error) {
      refusal = error;
    }
    if (!mounted) return null;
    setState(() => isSaving = false);
    if (refusal == null) {
      ref.invalidate(accountNamesProvider);
      say(done);
      close();
      return null;
    }
    if (refusal.failure == AppFailure.unauthorized) {
      endSession();
      return null;
    }
    final strings = AppLocalizations.of(context);
    switch (refusal.code) {
      case 'change_too_soon':
        // The page below then shows from when on.
        ref.invalidate(accountNamesProvider);
        say(strings.namesTooSoon);
        close();
        return null;
      case 'invalid_display_name' ||
          'invalid_username' ||
          'name_not_allowed' ||
          'username_unavailable':
        return refusal;
      default:
        say(namesFailureText(refusal, strings));
        return null;
    }
  }
}
