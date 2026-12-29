import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// Stands in for a page that could not be opened. The backend gives no
/// reason for something a person may not see, so neither does the app.
class ItemProblem extends StatelessWidget {
  const ItemProblem({
    required this.failure,
    required this.onRetry,
    required this.onClose,
    super.key,
  });

  final AppFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final (icon, title, message, canRetry) = switch (failure) {
      AppFailure.networkUnavailable || AppFailure.timeout => (
        AppIcons.offline,
        strings.offlineTitle,
        strings.offlineBody,
        true,
      ),
      AppFailure.notFound => (
        AppIcons.problem,
        strings.itemGoneTitle,
        strings.itemGoneBody,
        false,
      ),
      AppFailure.rateLimited => (
        AppIcons.problem,
        strings.homeFailedTitle,
        strings.actionTooMany,
        false,
      ),
      _ => (
        AppIcons.problem,
        strings.homeFailedTitle,
        strings.homeFailedBody,
        true,
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: RoundIconButton(
                  icon: AppIcons.close,
                  label: strings.close,
                  onTap: onClose,
                ),
              ),
            ),
            Expanded(
              child: MessageView(
                icon: icon,
                title: title,
                message: message,
                actionLabel: canRetry ? strings.tryAgain : null,
                onAction: canRetry ? onRetry : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown in the place of the button while the page loads.
class ItemLoading extends StatelessWidget {
  const ItemLoading({this.color, super.key});

  /// White, for the midnight page, when null.
  final Color? color;

  static const _spinner = 24.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSpacing.minTapTarget,
    child: Center(
      child: SizedBox.square(
        dimension: _spinner,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: color ?? AppPanelColors.of(context).onFeature,
          semanticsLabel: AppLocalizations.of(context).homeLoading,
        ),
      ),
    ),
  );
}
