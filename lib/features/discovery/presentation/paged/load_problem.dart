import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Says why a list did not load, with the one step that can help.
class LoadProblem extends StatelessWidget {
  const LoadProblem({
    required this.error,
    required this.onRetry,
    required this.onFinishProfile,
    super.key,
  });

  final Object? error;
  final VoidCallback onRetry;
  final VoidCallback onFinishProfile;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final error = this.error;
    final needsProfile =
        error is AppException &&
        ActionRefusal.of(error) == ActionRefusal.profileIncomplete;
    if (needsProfile) {
      return MessageView(
        icon: AppIcons.person,
        title: strings.needsProfileTitle,
        message: strings.needsProfileBody,
        actionLabel: strings.needsProfileAction,
        onAction: onFinishProfile,
      );
    }
    final failure = error is AppException
        ? error.failure
        : AppFailure.unexpected;
    final isOffline =
        failure == AppFailure.networkUnavailable ||
        failure == AppFailure.timeout;
    return MessageView(
      icon: isOffline ? AppIcons.offline : AppIcons.problem,
      title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
      message: isOffline ? strings.offlineBody : strings.homeFailedBody,
      actionLabel: strings.tryAgain,
      onAction: onRetry,
    );
  }
}
