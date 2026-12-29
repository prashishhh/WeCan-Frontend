import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';

/// Says who sees what, and lets others see the profile once the person
/// agrees. Nobody is shown without this page.
class ShowProfilePage extends ConsumerStatefulWidget {
  const ShowProfilePage({
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onClose;

  /// Opens the steps that are left, when one turns out to be missing.
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ShowProfilePage> createState() => _ShowProfilePageState();
}

class _ShowProfilePageState extends ConsumerState<ShowProfilePage>
    with ActionRunner {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  Future<void> _agree(ProfileData data) async {
    final strings = _strings;
    final consent = data.profile.consent;
    if (consent == null) return _notNow();
    String? problem;
    final worked = await run(() async {
      try {
        await ref.read(profileControllerProvider.notifier).show(consent.id);
      } on AppException catch (error) {
        problem = error.code;
        if (!const {
          'consent_outdated',
          'consent_unavailable',
          'profile_incomplete',
        }.contains(problem)) {
          rethrow;
        }
        await reload();
      }
    });
    if (!mounted) return;
    switch (problem) {
      case 'consent_outdated':
        say(strings.profileConsentChanged);
      case 'consent_unavailable':
        _notNow();
      case 'profile_incomplete':
        await _finishFirst();
      default:
        if (!worked) return;
        unawaited(AppHaptics.success());
        say(strings.profileNowVisible);
        widget.onClose();
    }
  }

  void _notNow() => say(_strings.profileShowUnavailable);

  Future<void> _finishFirst() async {
    final strings = _strings;
    final open = ref.read(profileControllerProvider).value?.open ?? const [];
    final needsPhoto = open.isEmpty || open.first == ProfileStep.photo;
    final goes = await showConfirmSheet(
      context,
      title: strings.profileOneMore,
      message: needsPhoto
          ? strings.profileOneMoreBody
          : strings.needsProfileBody,
      confirmLabel: needsPhoto
          ? strings.coverChoose
          : strings.needsProfileAction,
      cancelLabel: strings.notNow,
    );
    if (!mounted) return;
    goes ? widget.onFinishProfile() : widget.onClose();
  }

  Future<void> _read(Uri url) async {
    // Written by WeCan and sent by its own backend, see decision 0006.
    final opened = await ref.read(externalLinkOpenerProvider).openChecked(url);
    if (!opened && mounted) say(_strings.linkOpenFailed);
  }

  @override
  Widget build(BuildContext context) => ProfileFrame(
    onBack: widget.onClose,
    onSessionEnded: widget.onSessionEnded,
    builder: _page,
  );

  Widget _page(BuildContext context, ProfileData data) {
    final strings = _strings;
    final consent = data.profile.consent;
    return AskPage(
      title: strings.profileShowTitle,
      hint: AskHint(strings.profileShowHint),
      onBack: widget.onClose,
      buttonLabel: strings.profileAgree,
      isBusy: isBusy,
      onDone: () => _agree(data),
      second: (label: strings.profileStayHidden, onTap: widget.onClose),
      children: [
        PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.mediumLarge,
            children: [
              ProfileParagraph(
                title: strings.profileOthersSee,
                body: data.answers.showsAge
                    ? strings.profileOthersSeeAge(data.profile.age)
                    : strings.profileOthersSeeNoAge,
              ),
              ProfileParagraph(
                title: strings.profileNobodySees,
                body: strings.profileNobodySeesBody,
              ),
              if (consent != null)
                Pressable(
                  onTap: () => _read(consent.url),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTapTarget,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: 1,
                      child: Text(
                        strings.profileReadUse,
                        style: AppTypography.callout
                            .withWeight(FontWeight.w600)
                            .style(Theme.of(context).colorScheme.primary),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A short title with a sentence that explains it.
class ProfileParagraph extends StatelessWidget {
  const ProfileParagraph({required this.title, required this.body, super.key});

  final String title;
  final String body;

  static const _maxTitleScale = 1.6;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.extraSmall,
    children: [
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTitleScale,
        child: Text(
          title,
          style: AppTypography.title2.style(
            Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      Text(
        body,
        style: AppTypography.body.style(AppPanelColors.of(context).secondary),
      ),
    ],
  );
}
