import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';

/// Sends the changes of an account page one at a time and explains a
/// refusal. Some steps are only for somebody who signed in a moment ago; the
/// person is then asked to sign in once more, and the step goes on.
mixin AccountAction<T extends StatefulWidget> on State<T> {
  /// Whether a change is on its way. Its button waits meanwhile.
  bool isBusy = false;

  /// Called when the server no longer accepts the session.
  void endSession();

  /// Opens the sign-in page. Returns whether the owner of the account signed
  /// in; anything else was already explained.
  Future<bool> confirmIdentity();

  /// What to say about a refusal that is special to the page. Null says that
  /// it did not work.
  String? refusalText(AppException refusal) => null;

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
    if (refusal == null) return true;
    if (refusal.failure == AppFailure.unauthorized) {
      endSession();
      return false;
    }
    if (refusal.code == 'recent_sign_in_required') {
      return await _isOwner() && mounted && await run(send);
    }
    say(refusalText(refusal) ?? _generalText(refusal));
    return false;
  }

  Future<bool> _isOwner() async {
    final strings = AppLocalizations.of(context);
    final goes = await showConfirmSheet(
      context,
      title: strings.identityTitle,
      message: strings.identityBody,
      confirmLabel: strings.signIn,
      cancelLabel: strings.cancel,
    );
    if (!goes || !mounted) return false;
    setState(() => isBusy = true);
    final isOwner = await confirmIdentity();
    if (!mounted) return false;
    setState(() => isBusy = false);
    return isOwner;
  }

  String _generalText(AppException refusal) {
    final strings = AppLocalizations.of(context);
    return switch (refusal.failure) {
      AppFailure.networkUnavailable ||
      AppFailure.timeout => strings.actionOffline,
      AppFailure.rateLimited => strings.actionTooMany,
      _ => strings.actionFailed,
    };
  }
}
