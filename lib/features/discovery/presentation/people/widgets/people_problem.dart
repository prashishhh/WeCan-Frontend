import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Says in large words why people, requests or connections did not load,
/// with the one step that can help.
class PeopleProblem extends StatelessWidget {
  const PeopleProblem({
    required this.error,
    required this.offline,
    required this.onRetry,
    required this.onFinishProfile,
    this.onSeeRequests,
    super.key,
  });

  final Object? error;

  /// What comes back with the connection.
  final String offline;
  final VoidCallback onRetry;
  final VoidCallback onFinishProfile;

  /// Something to do while no more people can be looked at.
  final VoidCallback? onSeeRequests;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final error = this.error;
    final (title, message, action, onAction) = switch (error) {
      AppException(code: 'profile_incomplete') => (
        strings.meetFirst,
        strings.meetFirstBody,
        strings.profileFinishYours,
        onFinishProfile,
      ),
      AppException(failure: AppFailure.rateLimited, :final retryAfter) => (
        strings.meetEnough,
        retryAfter == null
            ? strings.meetEnoughLater
            : strings.meetEnoughMinutes(
                (retryAfter.inSeconds / Duration.secondsPerMinute).ceil(),
              ),
        onSeeRequests == null ? strings.tryAgain : strings.meetSeeRequests,
        onSeeRequests ?? onRetry,
      ),
      final AppException error when isAboutConnection(error) => (
        strings.meetOffline,
        offline,
        strings.tryAgain,
        onRetry,
      ),
      _ => (
        strings.homeFailedTitle,
        strings.homeFailedBody,
        strings.tryAgain,
        onRetry,
      ),
    };
    return PeopleMessage(
      title: title,
      message: message,
      actionLabel: action,
      onAction: onAction,
    );
  }
}

/// A [PageMessage] in the middle of a page of People, with a second way on.
class PeopleMessage extends StatelessWidget {
  const PeopleMessage({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.second,
    super.key,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final ({String label, VoidCallback onTap})? second;

  @override
  Widget build(BuildContext context) {
    final second = this.second;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.huge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageMessage(
            title: title,
            message: message,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          if (second != null) ...[
            const SizedBox(height: AppSpacing.small),
            WeCanButton(
              label: second.label,
              kind: WeCanButtonKind.text,
              onPressed: second.onTap,
            ),
          ],
        ],
      ),
    );
  }
}
