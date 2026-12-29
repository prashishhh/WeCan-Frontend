import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/event_host/event_host_controllers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';

/// Everything the organizer of an event wrote, newest first. For the
/// organizer and for people who registered.
class UpdatesPage extends ConsumerWidget {
  const UpdatesPage({
    required this.plan,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ItemRef plan;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final provider = eventUpdatesProvider(plan.id);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final now = ref.watch(currentTimeProvider);
    final list = ref.watch(provider);
    final details = ref.watchPlan<EventDetails>(plan);
    if (details == null) {
      return PlanPending(
        plan: plan,
        onBack: onBack,
        onSessionEnded: onSessionEnded,
      );
    }
    return PagedListPage<EventUpdate>(
      header: PageBar(title: details.item.title, onBack: onBack),
      title: strings.updatesTitle,
      emptyText: null,
      lead: list.value?.items.isEmpty ?? false
          ? PeopleMessage(
              title: strings.updatesNone,
              message: details.isOwn
                  ? strings.updatesNoneOwn
                  : strings.updatesNoneBody,
            )
          : null,
      list: list,
      itemBuilder: (context, update, _) => _UpdateEntry(
        key: ValueKey(update.id),
        when: text.since(update.sentAt, now: now),
        words: update.text,
      ),
      onBack: onBack,
      onRefresh: () async {
        final worked = await ref.read(provider.notifier).refresh();
        if (!worked && context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.refreshFailed)));
        }
      },
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
      onFinishProfile: onFinishProfile,
    );
  }
}

class _UpdateEntry extends StatelessWidget {
  const _UpdateEntry({required this.when, required this.words, super.key});

  final String when;
  final String words;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.extraSmall,
          children: [
            Text(
              when,
              style: AppTypography.footnote
                  .withWeight(FontWeight.w600)
                  .style(scheme.primary),
            ),
            Text(words, style: AppTypography.title3.style(scheme.onSurface)),
          ],
        ),
      ),
    );
  }
}
