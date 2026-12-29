import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Says in the place of the rows why there are none.
class PeopleMessage extends StatelessWidget {
  const PeopleMessage({required this.title, this.message, super.key});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.extraSmall,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.title2.style(
              Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        if (message != null)
          Text(
            message,
            style: AppTypography.body.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
      ],
    );
  }
}

/// Says why the rows did not load, with a button to try again.
class PeopleProblem extends StatelessWidget {
  const PeopleProblem({required this.error, required this.onRetry, super.key});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final error = this.error;
    final isOffline = error is AppException && isAboutConnection(error);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.medium,
      children: [
        PeopleMessage(
          title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
          message: isOffline ? strings.offlineBody : strings.homeFailedBody,
        ),
        PillButton(label: strings.tryAgain, onTap: onRetry),
      ],
    );
  }
}

/// A sentence above the rows that belongs to all of them.
class PeopleNote extends StatelessWidget {
  const PeopleNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.large),
    child: Text(
      text,
      style: AppTypography.callout.style(
        Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}
