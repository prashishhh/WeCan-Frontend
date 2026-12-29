import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// Stands in for a community or a post that could not be opened. The
/// backend gives no reason for something a person may not see, so neither
/// does the app.
class CommunityProblem extends StatelessWidget {
  const CommunityProblem({
    required this.error,
    required this.offline,
    required this.gone,
    required this.onRetry,
    required this.onBack,
    super.key,
  });

  final Object? error;

  /// What comes back with the connection.
  final String offline;

  /// Said when it is not there any more.
  final String gone;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  static const _share = 0.14;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final (title, message, canRetry) = switch (error) {
      AppException(failure: AppFailure.notFound || AppFailure.forbidden) => (
        strings.communityGoneTitle,
        gone,
        false,
      ),
      final AppException error when isAboutConnection(error) => (
        strings.meetOffline,
        offline,
        true,
      ),
      _ => (strings.homeFailedTitle, strings.homeFailedBody, true),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: RoundIconButton(
                  icon: AppIcons.back,
                  label: strings.backLabel,
                  onTap: onBack,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: MediaQuery.sizeOf(context).height * _share,
                  bottom: AppSpacing.large,
                ),
                child: PageInset(
                  child: PageMessage(
                    title: title,
                    message: message,
                    actionLabel: canRetry ? strings.tryAgain : null,
                    onAction: canRetry ? onRetry : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
