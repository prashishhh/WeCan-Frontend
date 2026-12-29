import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_toolbar.dart';

/// One or two words about how the person stands, such as "You applied".
class LetterTag extends StatelessWidget {
  const LetterTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.smallMedium,
      vertical: AppSpacing.extraSmall,
    ),
    decoration: ShapeDecoration(
      color: AppPanelColors.of(context).tint,
      shape: const StadiumBorder(),
    ),
    child: Text(
      label,
      style: AppTypography.footnote
          .withWeight(FontWeight.w600)
          .style(Theme.of(context).colorScheme.primary),
    ),
  );
}

/// The same with a sentence, where the person has to know more.
class LetterNews extends StatelessWidget {
  const LetterNews({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.extraSmall,
    children: [
      Text(
        title,
        style: AppTypography.title3
            .withWeight(FontWeight.w700)
            .style(Theme.of(context).colorScheme.onSurface),
      ),
      Text(
        message,
        style: AppTypography.callout.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
    ],
  );
}

/// A small sentence between the buttons.
class LetterTip extends StatelessWidget {
  const LetterTip(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    textAlign: TextAlign.center,
    style: AppTypography.footnote.style(AppPanelColors.of(context).secondary),
  );
}

/// Looks like the start of a message, and opens the sheet to write one.
class WriteBar extends StatelessWidget {
  const WriteBar({required this.name, required this.onTap, super.key});

  final String name;

  /// Null while something is being sent.
  final VoidCallback? onTap;

  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      label: '${strings.opportunityApply}. ${strings.opportunityWrite(name)}',
      radius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.mediumLarge,
          AppSpacing.small,
          AppSpacing.small,
          AppSpacing.small,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(_minHeight / 2),
        ),
        child: Row(
          spacing: AppSpacing.small,
          children: [
            Expanded(
              child: Text(
                strings.opportunityWrite(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.style(colors.secondary),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.mediumLarge,
                vertical: AppSpacing.small,
              ),
              decoration: ShapeDecoration(
                color: scheme.primary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                strings.opportunityApply,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(scheme.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stands in for the letter until it has loaded.
class LetterSkeleton extends StatelessWidget {
  const LetterSkeleton({required this.onBack, super.key});

  final VoidCallback onBack;

  static const _face = 64.0;
  static const _lines = [1.0, 0.94, 1.0, 0.6];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          LetterToolbar(onBack: onBack),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.mediumLarge,
              ),
              child: PageInset(
                child: Skeleton(
                  label: AppLocalizations.of(context).homeLoading,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.smallMedium,
                    children: [
                      const Row(
                        spacing: AppSpacing.medium,
                        children: [
                          SkeletonBox(
                            height: _face,
                            width: _face,
                            radius: AppRadius.pill,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppSpacing.small,
                            children: [
                              SkeletonBox(
                                height: 18,
                                width: 90,
                                radius: AppRadius.small,
                              ),
                              SkeletonBox(
                                height: 14,
                                width: 130,
                                radius: AppRadius.small,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.small),
                      const SkeletonBox(height: 40, radius: AppRadius.small),
                      const FractionallySizedBox(
                        widthFactor: 0.6,
                        child: SkeletonBox(height: 40, radius: AppRadius.small),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      for (final share in _lines)
                        FractionallySizedBox(
                          widthFactor: share,
                          child: const SkeletonBox(
                            height: 15,
                            radius: AppRadius.small,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Says why the letter could not be opened. The backend gives no reason for
/// one that a person may not see, so neither does the app.
class LetterProblem extends StatelessWidget {
  const LetterProblem({
    required this.failure,
    required this.onRetry,
    required this.onSeeOthers,
    required this.onBack,
    super.key,
  });

  final AppFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onSeeOthers;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final (title, message, action, onAction) = switch (failure) {
      AppFailure.networkUnavailable || AppFailure.timeout => (
        strings.offlineTitle,
        strings.opportunityOffline,
        strings.tryAgain,
        onRetry,
      ),
      AppFailure.notFound => (
        strings.opportunityGoneTitle,
        strings.opportunityGoneBody,
        strings.opportunitySeeOthers,
        onSeeOthers,
      ),
      _ => (
        strings.homeFailedTitle,
        strings.homeFailedBody,
        strings.tryAgain,
        onRetry,
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            LetterToolbar(onBack: onBack),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: PageInset(
                    child: PageMessage(
                      title: title,
                      message: message,
                      actionLabel: action,
                      onAction: onAction,
                    ),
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

/// The steps below a letter, in the usual sizes.
class LetterButton extends StatelessWidget {
  const LetterButton({
    required this.label,
    required this.onTap,
    this.isMain = false,
    this.isBusy = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  /// The one step that matters most.
  final bool isMain;

  /// Whether something is being sent. The main step shows it.
  final bool isBusy;

  @override
  Widget build(BuildContext context) => WeCanButton(
    label: label,
    kind: isMain ? WeCanButtonKind.primary : WeCanButtonKind.tonal,
    loading: isBusy && isMain,
    onPressed: isBusy && !isMain ? null : onTap,
  );
}
