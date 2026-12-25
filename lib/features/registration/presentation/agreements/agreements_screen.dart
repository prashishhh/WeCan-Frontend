import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/presentation/agreements/agreements_controller.dart';
import 'package:we_can/features/registration/presentation/agreements/widgets/consent_tile.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

/// Step 3 of sign-up: accept the Terms of Service, acknowledge the Privacy
/// Policy, and optionally opt in to marketing emails.
///
/// Nothing is ticked in advance. Each row opens its document in the
/// in-app browser.
class AgreementsScreen extends ConsumerWidget {
  const AgreementsScreen({
    required this.onBack,
    required this.onSaved,
    required this.onDetour,
    super.key,
  });

  final VoidCallback onBack;

  /// Called with the next step the server named, normally `complete`.
  final void Function(String nextStep) onSaved;

  /// Called when sign-up must go elsewhere, such as after the token expired.
  final void Function(RegistrationDetour detour) onDetour;

  static const step = 3;
  static const totalSteps = 4;

  static String _title(AppLocalizations strings, DocumentType type) =>
      switch (type) {
        DocumentType.terms => strings.agreeTerms,
        DocumentType.privacy => strings.agreePrivacy,
        DocumentType.marketing => strings.agreeMarketing,
      };

  Future<void> _read(
    BuildContext context,
    WidgetRef ref,
    RegistrationDocument document,
  ) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(document.url);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(agreementsControllerProvider, (previous, next) {
      if (next.nextStep != null && previous?.nextStep == null) {
        onSaved(next.nextStep!);
      }
      if (next.detour case final detour? when previous?.detour == null) {
        onDetour(detour);
      }
    });
    final state = ref.watch(agreementsControllerProvider);
    final controller = ref.read(agreementsControllerProvider.notifier);
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final problem = switch (state.problem) {
      AgreementsProblem.outdated => strings.agreementsOutdated,
      AgreementsProblem.unavailable => strings.agreementsUnavailable,
      AgreementsProblem.tooManyRequests => strings.tooManyAttempts,
      AgreementsProblem.connection => strings.connectionProblem,
      null => null,
    };

    final Widget body;
    if (state.loading && state.documents.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.only(top: AppSpacing.extraLarge),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final document in state.documents) ...[
            ConsentTile(
              title: _title(strings, document.type),
              subtitle: document.required
                  ? strings.agreementRequired
                  : strings.agreementOptional,
              checked: state.checked.contains(document.id),
              onChanged: () => controller.toggle(document),
              readLabel: strings.readDocument,
              onRead: () => _read(context, ref, document),
            ),
            const SizedBox(height: AppSpacing.smallMedium),
          ],
          if (problem != null) ...[
            const SizedBox(height: AppSpacing.small),
            Semantics(
              liveRegion: true,
              child: Text(
                problem,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
            if (state.documents.isEmpty) ...[
              const SizedBox(height: AppSpacing.small),
              Align(
                alignment: Alignment.centerLeft,
                child: WeCanButton(
                  label: strings.tryAgain,
                  kind: WeCanButtonKind.text,
                  onPressed: controller.load,
                ),
              ),
            ],
          ],
        ],
      );
    }

    return StepScaffold(
      step: step,
      totalSteps: totalSteps,
      stepLabel: strings.stepOf(step, totalSteps),
      title: strings.agreementsTitle,
      subtitle: strings.agreementsBody,
      backLabel: strings.backLabel,
      onBack: onBack,
      body: body,
      action: WeCanButton(
        label: strings.continueAction,
        kind: WeCanButtonKind.dark,
        loading: state.saving,
        onPressed: state.canContinue ? controller.save : null,
      ),
    );
  }
}
