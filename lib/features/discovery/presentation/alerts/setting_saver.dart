import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// Says when a setting was not saved. The setting itself shows what the
/// backend has.
mixin SettingSaver<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// Called when the server no longer accepts the session.
  void endSession();

  void say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> save(Future<void> Function() send) async {
    AppFailure? failure;
    try {
      await send();
    } on AppException catch (error) {
      failure = error.failure;
    }
    if (!mounted || failure == null) return;
    failure == AppFailure.unauthorized
        ? endSession()
        : say(AppLocalizations.of(context).settingsNotSaved);
  }
}
