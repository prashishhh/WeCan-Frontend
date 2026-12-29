import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/event_host/event_host_controllers.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';

/// Writes to everybody who registered for the person's own event. Right
/// after it was cancelled, it asks for the reason.
class WriteUpdatePage extends ConsumerStatefulWidget {
  const WriteUpdatePage({
    required this.plan,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.saysWhy = false,
    super.key,
  });

  final ItemRef plan;

  /// Whether the event was cancelled a moment ago.
  final bool saysWhy;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<WriteUpdatePage> createState() => _WriteUpdatePageState();
}

class _WriteUpdatePageState extends ConsumerState<WriteUpdatePage>
    with ActionRunner {
  final _words = TextEditingController();

  /// Stays the same with every attempt, so that nobody is told twice.
  final _clientId = newIdempotencyKey();
  String? _problem;

  /// How long after its end or cancellation an event can send updates.
  static const _open = Duration(days: 7);

  bool get _isEmpty => _words.text.trim().isEmpty;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() =>
      ref.read(itemControllerProvider(widget.plan).notifier).reload();

  Future<void> _close() async {
    if (isBusy) return;
    if (!_isEmpty) {
      final strings = AppLocalizations.of(context);
      final sure = await showConfirmSheet(
        context,
        title: strings.updateDiscardTitle,
        message: strings.updateDiscardBody,
        confirmLabel: strings.makePlanLeave,
        cancelLabel: strings.makePlanStay,
      );
      if (!sure || !mounted) return;
    }
    widget.onClose();
  }

  Future<void> _send() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    String? problem;
    final worked = await run(() async {
      try {
        await ref
            .read(planHostProvider)
            .sendUpdate(
              widget.plan.id,
              clientUpdateId: _clientId,
              text: _words.text.trim(),
            );
      } on AppException catch (error) {
        problem = switch (error) {
          AppException(failure: AppFailure.rateLimited) => strings.updateLimit(
            EventUpdate.aDay,
          ),
          AppException(code: 'event_closed') => strings.updateClosed,
          // A message at the bottom would cover the button.
          _ when isAboutText(error) || isAboutConnection(error) =>
            actionFailureText(error, strings),
          _ => null,
        };
        if (problem == null) rethrow;
      }
    });
    if (!worked || !mounted) return;
    if (problem != null) {
      unawaited(AppHaptics.warning());
      return setState(() => _problem = problem);
    }
    unawaited(AppHaptics.success());
    ref.invalidate(eventUpdatesProvider(widget.plan.id));
    say(strings.updateSent);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watchPlan<EventDetails>(widget.plan);
    return PopScope(
      canPop: _isEmpty && !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: details == null
          ? PlanPending(
              plan: widget.plan,
              onBack: widget.onClose,
              onSessionEnded: widget.onSessionEnded,
            )
          : _question(context, details),
    );
  }

  Widget _question(BuildContext context, EventDetails details) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final saysWhy = widget.saysWhy;
    return QuestionLayout(
      isFirst: true,
      title: details.item.title,
      onBack: _close,
      nextLabel: strings.updateSend(details.registered),
      onNext: _isEmpty || isBusy ? null : _send,
      second: saysWhy ? (label: strings.notNow, onTap: _close) : null,
      children: [
        if (saysWhy) ...[
          PageInset(
            child: Semantics(
              header: true,
              child: Text(
                strings.updateWhyTitle,
                style: AppTypography.title1.style(colors.onFeature),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.extraSmall),
          PageInset(
            child: Text(
              strings.updateWhyBody,
              style: AppTypography.body.style(colors.onFeatureSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.large),
        ],
        PageInset(
          child: NoteField(
            controller: _words,
            enabled: !isBusy,
            error: _problem,
            hint: saysWhy ? strings.updateWhyHint : strings.updateHint,
            help: saysWhy
                ? strings.updateWhyHelp(
                    text.date(ref.read(clockProvider)().add(_open)),
                  )
                : strings.updateHelp(EventUpdate.aDay),
            look: saysWhy ? NoteLook.words : NoteLook.headline,
            limit: EventUpdate.longest,
            keyboardType: TextInputType.multiline,
            onChanged: () => setState(() => _problem = null),
          ),
        ),
      ],
    );
  }
}
