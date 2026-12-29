import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/event_host/event_host_controllers.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';

/// Who registered for the person's own event. The organizer sees names and
/// nothing else, and can take a seat away before the start.
class GuestsPage extends ConsumerStatefulWidget {
  const GuestsPage({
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
  ConsumerState<GuestsPage> createState() => _GuestsPageState();
}

class _GuestsPageState extends ConsumerState<GuestsPage> with ActionRunner {
  EventGuestsController get _list =>
      ref.read(eventGuestsProvider(widget.plan.id).notifier);

  Future<void> _reloadEvent() =>
      ref.read(itemControllerProvider(widget.plan).notifier).reload();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async {
    await _list.refresh();
    if (mounted) await _reloadEvent();
  }

  Future<void> _remove(EventGuest guest) async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.peopleRemoveTitle(guest.name),
      message: strings.guestsRemoveBody(guest.name),
      confirmLabel: strings.peopleRemove,
      cancelLabel: strings.peopleKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final removed = await run(
      () =>
          ref.read(planHostProvider).removeGuest(widget.plan.id, guest.userId),
    );
    if (!removed) return;
    _list.change(
      (guests) => [
        for (final one in guests)
          if (one.userId != guest.userId) one,
      ],
    );
    await _reloadEvent();
  }

  Future<void> _refresh() async {
    unawaited(_reloadEvent());
    final worked = await _list.refresh();
    if (!worked && mounted) say(AppLocalizations.of(context).refreshFailed);
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watchPlan<EventDetails>(widget.plan);
    return details == null
        ? PlanPending(
            plan: widget.plan,
            onBack: widget.onBack,
            onSessionEnded: widget.onSessionEnded,
          )
        : _guests(context, details);
  }

  Widget _guests(BuildContext context, EventDetails details) {
    final strings = AppLocalizations.of(context);
    final provider = eventGuestsProvider(widget.plan.id);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final startsAt = details.item.startsAt;
    final canRemove =
        details.status == PlanStatus.published &&
        ref.watch(currentTimeProvider.select(startsAt.isAfter));
    final hasGuests = details.registered > 0;
    return PagedListPage<EventGuest>(
      header: PageBar(title: details.item.title, onBack: widget.onBack),
      title: hasGuests
          ? strings.guestsCount(details.registered)
          : strings.guestsNone,
      subtitle: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
        child: Text(
          hasGuests
              ? strings.guestsSeatsLeft(details.seatsLeft, details.capacity)
              : strings.guestsNoneBody,
          style: AppTypography.callout.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
      ),
      // The title says it already.
      emptyText: null,
      list: ref.watch(provider),
      itemBuilder: (context, guest, _) => PersonRow(
        key: ValueKey(guest.userId),
        name: guest.name,
        line: text.pastDay(guest.registeredAt),
        hasFace: false,
        actions: [
          if (canRemove)
            PillButton(
              label: strings.peopleRemove,
              kind: PillKind.quiet,
              semanticLabel: strings.peopleAnswer(
                strings.peopleRemove,
                guest.name,
              ),
              onTap: isBusy ? null : () => _remove(guest),
            ),
        ],
      ),
      onBack: widget.onBack,
      onRefresh: _refresh,
      onLoadMore: ({again = false}) => _list.loadMore(again: again),
      onFinishProfile: widget.onFinishProfile,
    );
  }
}
