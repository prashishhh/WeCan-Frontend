import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_offer.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/event_host/event_host_controllers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_actions.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_header.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_problem.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_providers.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_facts.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_menu.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/member_faces.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_buttons.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_look.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_words.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/update_card.dart';
import 'package:we_can/features/discovery/presentation/plan_people/plan_people_controllers.dart';
import 'package:we_can/features/discovery/presentation/plans/plans_controller.dart';

part 'plan_page_activity.dart';
part 'plan_page_event.dart';

/// When the group chat of a cancelled activity stops taking messages.
final _chatEndProvider = FutureProvider.autoDispose.family<DateTime?, String>(
  (ref, conversationId) async =>
      (await ref.watch(chatRepositoryProvider).conversation(conversationId))
          .closesAt,
  // The page is fine without the day.
  retry: (_, _) => null,
);

/// The page of one activity or event: what it is, how the person stands
/// with it, and what they can do next. Whoever hosts it looks after it from
/// here.
class PlanPage extends ConsumerStatefulWidget {
  const PlanPage({
    required this.plan,
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  /// An activity or an event.
  final ItemRef plan;

  /// The card that was tapped. It is shown while the page loads.
  final DiscoveryItem? preview;

  /// Opens a page over this one.
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends ConsumerState<PlanPage>
    with ActionRunner, ItemActions {
  ItemRef get _plan => widget.plan;
  PlanType get _type => PlanType.of(_plan.type)!;
  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemController get _controller =>
      ref.read(itemControllerProvider(_plan).notifier);

  @override
  ItemRef get itemRef => _plan;

  @override
  void closePage() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() => _controller.reload();

  void _openPart(PlanPart part) =>
      widget.onOpen(PlanPartDestination(_plan, part));

  Future<bool> _change(Future<void> Function(ItemRepository) send) =>
      run(() => _controller.change(send));

  /// Joining, asking to, accepting an invitation and registering are one
  /// step for the backend.
  Future<void> _join() async {
    if (await _change((items) => items.join(_plan))) {
      unawaited(AppHaptics.success());
    }
  }

  Future<void> _refuse() => _change((items) => items.leave(_plan));

  /// Gives a seat or a request back, after asking.
  Future<void> _leave({
    required String title,
    required String message,
    required String action,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: action,
      cancelLabel: _strings.notNow,
    );
    if (sure && mounted) await _change((items) => items.leave(_plan));
  }

  /// Lets others see the person's draft.
  Future<void> _publish() async {
    PlanStatus? status;
    PlanRefusal? refusal;
    final worked = await run(() async {
      try {
        await _controller.change((_) async {
          status = await ref.read(planMakerProvider).publish(_type, _plan.id);
        });
      } on AppException catch (error) {
        refusal = mounted ? planRefusal(error, _strings) : null;
        if (refusal == null) rethrow;
      }
    });
    if (!worked) return;
    // The questions say what to do about it, and "Edit" opens them.
    if (refusal case (:final message, step: _, field: _)) return say(message);
    unawaited(ref.read(keptPlanProvider).forget(_plan.id));
    unawaited(AppHaptics.success());
    say(switch ((status, _type)) {
      (PlanStatus.waitingForCheck, _) => _strings.makePlanChecking,
      (_, PlanType.activity) => _strings.makePlanOn,
      (_, PlanType.event) => _strings.makePlanEventOn,
    });
  }

  Future<void> _deleteDraft() async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.draftDeleteTitle,
      message: _strings.draftDeleteBody,
      confirmLabel: _strings.draftDelete,
      cancelLabel: _strings.draftKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final deleted = await run(
      () => ref.read(planMakerProvider).cancel(_type, _plan.id),
    );
    if (!deleted) return;
    unawaited(ref.read(keptPlanProvider).forget(_plan.id));
    ref
      ..invalidate(plansProvider)
      ..invalidate(homeControllerProvider);
    say(_strings.draftDeleted);
    widget.onClose();
  }

  Future<void> _openPlanMenu(
    ItemDetails details,
    List<PlanMenuChoice> choices,
  ) async {
    final choice = await showPlanMenu(
      context,
      title: titleOf(details.item),
      type: _type,
      choices: choices,
    );
    if (!mounted) return;
    switch (choice) {
      case PlanMenuChoice.people:
        _openPart(PlanPart.going);
      case PlanMenuChoice.updates:
        _openPart(PlanPart.updates);
      case PlanMenuChoice.edit:
        _openPart(PlanPart.edit);
      case PlanMenuChoice.cancel:
        await _cancel(details);
      case null:
        break;
    }
  }

  Future<void> _cancel(ItemDetails details) async {
    final isWaiting =
        details is EventDetails && details.status == PlanStatus.waitingForCheck;
    final hasGuests = details is EventDetails && details.registered > 0;
    final sure = await showConfirmSheet(
      context,
      title: _strings.planCancelTitle(titleOf(details.item)),
      message: isWaiting
          ? _strings.planCancelWaitingBody
          : _type == PlanType.activity
          ? _strings.planCancelActivityBody
          : _strings.planCancelEventBody,
      confirmLabel: _type == PlanType.activity
          ? _strings.planMenuCancelActivity
          : _strings.planMenuCancelEvent,
      cancelLabel: _strings.draftKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final cancelled = await _change(
      (_) => ref.read(planMakerProvider).cancel(_type, _plan.id),
    );
    if (!cancelled) return;
    // Nobody can answer an event, so its organizer is asked for a reason.
    if (hasGuests) return _openPart(PlanPart.sayWhy);
    say(
      _type == PlanType.activity
          ? _strings.planCancelled
          : _strings.planCancelledQuietly,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = itemControllerProvider(_plan);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    final data = state.value;
    if (data == null && state.hasError && !state.isLoading) {
      final error = state.error;
      return ItemProblem(
        failure: error is AppException ? error.failure : AppFailure.unexpected,
        onRetry: () => ref.invalidate(provider),
        onClose: widget.onClose,
      );
    }
    return switch (data?.details) {
      final ActivityDetails details => _activity(details, data!.isSaved),
      final EventDetails details => _event(details, data!.isSaved),
      _ => _loading(),
    };
  }

  DiscoveryText _text() =>
      DiscoveryText(context, today: ref.watch(todayProvider));

  /// What the tapped card said already, until the rest is there.
  Widget _loading() {
    final toolbar = PlanToolbar(onClose: widget.onClose);
    final preview = widget.preview;
    final colors = PlanColors.of(context, _type);
    final (picture, startsAt, title) = switch (preview) {
      Activity(:final hostName, :final hostPhoto) => (
        HostPicture(name: hostName, photo: hostPhoto?.small),
        preview.startsAt,
        preview.title,
      ),
      Event(:final cover) => (
        CoverPicture(cover: cover, category: ''),
        preview.startsAt,
        preview.title,
      ),
      _ => (null, null, null),
    };
    if (picture == null || startsAt == null || title == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              toolbar,
              Expanded(child: ItemLoading(color: colors.quiet)),
            ],
          ),
        ),
      );
    }
    return PlanLook(
      picture: picture,
      startsAt: startsAt,
      title: title,
      text: _text(),
      toolbar: toolbar,
      buttons: [ItemLoading(color: colors.words)],
      children: const [],
    );
  }

  /// The toolbar of a plan. Whoever hosts it gets its own menu, and nobody
  /// saves or reports what is their own.
  PlanToolbar _toolbar(
    ItemDetails details,
    bool? isSaved, {
    required List<PlanMenuChoice> choices,
  }) => details.isOwn
      ? PlanToolbar(
          onClose: widget.onClose,
          moreLabel: _strings.planMenu,
          onMore: choices.isEmpty
              ? null
              : () => _openPlanMenu(details, choices),
        )
      : PlanToolbar(
          onClose: widget.onClose,
          isSaved: isSaved,
          onSave: toggleSaved,
          onMore: () => openSafetyMenu(details.item),
        );

  /// Leads to other plans once this one is nothing for the person.
  PlanAction _seeOthers() => switch (_type) {
    PlanType.activity => (
      label: _strings.planSeeOtherActivities,
      onTap: () =>
          widget.onOpen(const SectionDestination(HomeSection.activities)),
    ),
    PlanType.event => (
      label: _strings.planSeeOtherEvents,
      onTap: () => widget.onOpen(const SectionDestination(HomeSection.events)),
    ),
  };
}
