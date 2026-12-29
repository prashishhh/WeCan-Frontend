import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Sends the changes of a page one at a time and explains a refusal, the
/// same way on every page. Nothing is sent again by itself.
mixin ActionRunner<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// Whether a change is on its way. Its button waits meanwhile.
  bool isBusy = false;

  /// Called when the server no longer accepts the session.
  void endSession();

  /// Called when the person wants to finish their profile first, or to show
  /// it to others.
  void finishProfile();

  /// Loads the page again after a refusal that shows it is out of date.
  Future<void> reload();

  void say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Sends one change. Returns whether it worked and the page is still
  /// there.
  Future<bool> run(Future<void> Function() send) async {
    if (isBusy) return false;
    setState(() => isBusy = true);
    AppException? refusal;
    try {
      await send();
    } on AppException catch (error) {
      refusal = error;
    }
    if (!mounted) return false;
    setState(() => isBusy = false);
    if (refusal != null) await explain(refusal);
    return refusal == null;
  }

  Future<void> explain(AppException refusal) async {
    if (refusal.failure == AppFailure.unauthorized) {
      endSession();
      return;
    }
    final strings = AppLocalizations.of(context);
    switch (ActionRefusal.of(refusal)) {
      case ActionRefusal.profileIncomplete:
        final finish = await showConfirmSheet(
          context,
          title: strings.needsProfileTitle,
          message: strings.needsProfileBody,
          confirmLabel: strings.needsProfileAction,
          cancelLabel: strings.notNow,
        );
        if (finish && mounted) finishProfile();
      case ActionRefusal.profileHidden:
        final show = await showConfirmSheet(
          context,
          title: strings.nowHiddenProfileTitle,
          message: strings.actionProfileHidden,
          confirmLabel: strings.profileShow,
          cancelLabel: strings.notNow,
        );
        if (show && mounted) finishProfile();
      case ActionRefusal.changed:
        say(actionFailureText(refusal, strings));
        await reload();
      case ActionRefusal.other:
        say(actionFailureText(refusal, strings));
    }
  }
}
