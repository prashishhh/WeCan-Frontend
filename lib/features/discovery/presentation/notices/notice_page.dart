import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/design_system/widgets/layout/sheet_toolbar.dart';
import 'package:we_can/features/discovery/domain/account_notice.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// One decision of the team about the person.
final noticeProvider = FutureProvider.autoDispose.family<AccountNotice, String>(
  (ref, id) => ref.watch(noticeRepositoryProvider).notice(id),
  retry: (_, _) => null,
);

/// Says what the team decided about the person, and which rule it is about.
class NoticePage extends ConsumerWidget {
  const NoticePage({
    required this.noticeId,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String noticeId;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = noticeProvider(noticeId);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    return LoadPage(
      title: AppLocalizations.of(context).noticeTitle,
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      onBack: onBack,
      builder: (notice) => _Notice(notice: notice, onBack: onBack),
    );
  }
}

class _Notice extends ConsumerWidget {
  const _Notice({required this.notice, required this.onBack});

  final AccountNotice notice;
  final VoidCallback onBack;

  Future<void> _readRules(BuildContext context, WidgetRef ref) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(ref.read(appConfigProvider).termsOfServiceUrl);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final isWarning = notice.kind == NoticeKind.warning;
    final rule = notice.rule;
    final date = DateFormat(
      'd MMMM',
      strings.localeName,
    ).format(NepalTime.of(notice.createdAt));
    return SheetPage(
      toolbar: SheetToolbar(onBack: onBack, isStep: true),
      toolbarHeight: SheetToolbar.height,
      top: FeatureWords(
        first: isWarning ? strings.noticeWarning : strings.noticeRemoved,
        second: isWarning
            ? strings.noticeForYou
            : strings.noticeRemovedWhat(notice.removed?.name ?? ''),
        message: strings.noticeDecided(date),
      ),
      buttons: [
        WeCanButton(
          label: strings.noticeReadRules,
          onPressed: () => _readRules(context, ref),
        ),
      ],
      child: PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.small,
          children: [
            Text(
              rule == null
                  ? strings.noticeOurRules
                  : strings.reportReason(rule.name),
              style: AppTypography.title1.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              isWarning ? strings.noticeWarningBody : strings.noticeRemovedBody,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
