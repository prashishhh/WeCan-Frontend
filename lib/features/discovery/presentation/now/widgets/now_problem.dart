import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Says why a page of WE CAN NOW has nothing to show, with the one step
/// that can help.
class NowProblem extends StatelessWidget {
  const NowProblem({
    required this.error,
    required this.onRetry,
    required this.onFinishProfile,
    this.onSeeOthers,
    super.key,
  });

  final Object? error;
  final VoidCallback onRetry;
  final VoidCallback onFinishProfile;

  /// Leads to the people who are free, from the page of one person or
  /// request that is over. Null on the main page, where not found means
  /// that WE CAN NOW is switched off.
  final VoidCallback? onSeeOthers;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.screenEdge),
    child: _message(AppLocalizations.of(context)),
  );

  Widget _message(AppLocalizations strings) {
    final error = this.error;
    final onSeeOthers = this.onSeeOthers;
    if (error is AppException) {
      if (ActionRefusal.of(error) == ActionRefusal.profileIncomplete) {
        return PageMessage(
          title: strings.needsProfileTitle,
          message: strings.nowProfileBody,
          actionLabel: strings.needsProfileAction,
          onAction: onFinishProfile,
        );
      }
      if (ActionRefusal.of(error) == ActionRefusal.profileHidden) {
        return PageMessage(
          title: strings.nowHiddenProfileTitle,
          message: strings.nowHiddenProfileBody,
          actionLabel: strings.profileShow,
          onAction: onFinishProfile,
        );
      }
      if (error.failure == AppFailure.notFound) {
        return onSeeOthers == null
            ? PageMessage(
                title: strings.nowOffTitle,
                message: strings.nowOffBody,
              )
            : PageMessage(
                title: strings.nowGoneTitle,
                message: strings.nowGoneBody,
                actionLabel: strings.nowSeeOthers,
                onAction: onSeeOthers,
              );
      }
    }
    final isOffline =
        error is AppException &&
        (error.failure == AppFailure.networkUnavailable ||
            error.failure == AppFailure.timeout);
    return PageMessage(
      title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
      message: isOffline ? strings.nowOfflineBody : strings.homeFailedBody,
      actionLabel: strings.tryAgain,
      onAction: onRetry,
    );
  }
}
