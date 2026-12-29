import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/layout/action_row.dart';
import 'package:we_can/design_system/widgets/layout/answer_row.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/link_row.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/privacy/blocked_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/confirm_hide.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';

/// Who can find the person, whom they blocked, and the legal pages.
class PrivacyPage extends ConsumerStatefulWidget {
  const PrivacyPage({
    required this.onOpen,
    required this.onBlocked,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  /// Opens showing the profile, or finishing it first.
  final ValueChanged<ProfilePart> onOpen;
  final VoidCallback onBlocked;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends ConsumerState<PrivacyPage> with ActionRunner {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishPart());

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  Future<void> _hide() async {
    if (!await confirmHide(context) || !mounted) return;
    if (await run(() => ref.read(profileControllerProvider.notifier).hide())) {
      say(_strings.profileNowHidden);
    }
  }

  void _show(ProfileData data) => widget.onOpen(
    data.standing == ProfileStanding.hidden
        ? const ShowPart()
        : const FinishPart(),
  );

  Future<void> _read(Uri page) async {
    final opened = await ref.read(externalLinkOpenerProvider).open(page);
    if (!opened && mounted) say(_strings.linkOpenFailed);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(profileControllerProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    return LoadPage(
      title: _strings.settingsPrivacy,
      value: ref.watch(profileControllerProvider),
      onRetry: () => ref.invalidate(profileControllerProvider),
      onBack: widget.onBack,
      builder: _page,
    );
  }

  Widget _page(ProfileData data) {
    final strings = _strings;
    final config = ref.watch(appConfigProvider);
    final isVisible = data.profile.isVisible;
    return AskPage(
      title: strings.settingsPrivacy,
      isStep: true,
      onBack: widget.onBack,
      children: [
        ActionRow(
          title: isVisible ? strings.settingsVisible : strings.settingsHidden,
          line: isVisible
              ? strings.privacyVisibleBody
              : strings.privacyHiddenBody,
          trailing: PillButton(
            label: isVisible ? strings.privacyHide : strings.privacyShow,
            semanticLabel: isVisible
                ? strings.profileHide
                : strings.profileShow,
            kind: isVisible ? PillKind.quiet : PillKind.primary,
            onTap: isBusy ? null : () => isVisible ? _hide() : _show(data),
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        AnswerRow(
          label: strings.blockedTitle,
          value: _blocked(ref.watch(blockedPeopleProvider).value),
          onTap: widget.onBlocked,
        ),
        const SizedBox(height: AppSpacing.large),
        LinkRow(
          label: strings.privacyPolicy,
          onTap: () => _read(config.privacyPolicyUrl),
        ),
        LinkRow(
          label: strings.termsOfService,
          onTap: () => _read(config.termsOfServiceUrl),
        ),
      ],
    );
  }

  /// Names the last one, and counts the others when all are known.
  String _blocked(PagedItems<BlockedPerson>? list) {
    final strings = _strings;
    if (list == null || list.nextCursor != null) return strings.blockedShow;
    return switch (list.items) {
      [] => strings.blockedNobody,
      [final one] => one.displayName,
      [final first, ...final others] => strings.blockedAndMore(
        first.displayName,
        others.length,
      ),
    };
  }
}
