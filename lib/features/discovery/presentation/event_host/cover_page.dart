import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_host.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';

/// The cover photo of the person's own event: choosing one, how the team's
/// check stands, and taking it away.
class CoverPage extends ConsumerStatefulWidget {
  const CoverPage({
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
  ConsumerState<CoverPage> createState() => _CoverPageState();
}

class _CoverPageState extends ConsumerState<CoverPage> with ActionRunner {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() =>
      ref.read(itemControllerProvider(widget.plan).notifier).reload();

  Future<bool> _change(Future<void> Function(PlanHost host) send) => run(
    () => ref
        .read(itemControllerProvider(widget.plan).notifier)
        .change((_) => send(ref.read(planHostProvider))),
  );

  Future<void> _choose() async {
    final strings = _strings;
    var isSent = false;
    String? problem;
    await run(() async {
      try {
        final path = await ref.read(photoPickerProvider).pick();
        if (path == null) return;
        await ref
            .read(itemControllerProvider(widget.plan).notifier)
            .change(
              (_) => ref
                  .read(planHostProvider)
                  .setCover(widget.plan.id, path: path),
            );
        isSent = true;
      } on AppException catch (error) {
        problem = switch (error.code) {
          'photo_not_readable' => strings.coverNotReadable,
          'photo_too_small' => strings.coverTooSmall,
          'photo_too_large' => strings.coverTooLarge,
          'photos_unavailable' => strings.coverUnavailable,
          _ => null,
        };
        if (problem == null) rethrow;
      }
    });
    if (!mounted) return;
    if (problem case final problem?) return say(problem);
    if (isSent) say(strings.coverSent);
  }

  Future<void> _remove() async {
    final strings = _strings;
    final sure = await showConfirmSheet(
      context,
      title: strings.coverRemoveTitle,
      message: strings.coverRemoveBody,
      confirmLabel: strings.coverRemove,
      cancelLabel: strings.peopleKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    if (await _change((host) => host.removeCover(widget.plan.id))) {
      say(strings.coverRemoved);
    }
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
        : _cover(context, details);
  }

  Widget _cover(BuildContext context, EventDetails details) {
    final strings = _strings;
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final current = details.item.cover;
    final next = details.newCover;
    final isRefused = next?.isRefused ?? false;
    final photo = next?.links.large ?? current?.large;
    final body = switch (next) {
      _ when isRefused => null,
      _? when current != null => strings.coverWaitsBody,
      _? => strings.coverWaitsFirst,
      null when current != null => strings.coverOn,
      null => strings.coverBody,
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageBar(title: details.item.title, onBack: widget.onBack),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
                child: PageInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          strings.coverTitle,
                          style: AppTypography.largeTitle.style(
                            scheme.onSurface,
                          ),
                        ),
                      ),
                      if (body != null)
                        Text(
                          body,
                          style: AppTypography.callout.style(secondary),
                        ),
                      const SizedBox(height: AppSpacing.mediumLarge),
                      _Picture(photo: photo),
                      const SizedBox(height: AppSpacing.medium),
                      if (next == null)
                        if (current == null)
                          Text(
                            strings.coverTeam,
                            style: AppTypography.footnote.style(secondary),
                          )
                        else
                          const SizedBox.shrink()
                      else ...[
                        Text(
                          isRefused ? strings.coverRefused : strings.coverWaits,
                          style: AppTypography.title3.style(scheme.onSurface),
                        ),
                        if (isRefused)
                          Text(
                            next.refusal ?? strings.coverRefusedBody,
                            style: AppTypography.callout.style(secondary),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.smallMedium,
              ),
              child: PageInset(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.small,
                  children: [
                    WeCanButton(
                      label: photo == null
                          ? strings.coverChoose
                          : strings.coverChooseOther,
                      loading: isBusy,
                      onPressed: _choose,
                    ),
                    // A refused photo is seen by nobody else.
                    if (current != null || (next != null && !isRefused))
                      WeCanButton(
                        label: strings.coverRemove,
                        kind: WeCanButtonKind.dangerText,
                        onPressed: isBusy ? null : _remove,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The photo, or an empty frame that says there is none.
class _Picture extends StatelessWidget {
  const _Picture({required this.photo});

  final String? photo;

  static const _shape = 1.52;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      child: AspectRatio(
        aspectRatio: _shape,
        child: PhotoOr(
          source: photo,
          builder: (context, photo, onFailed) => photo != null
              ? Photo(photo, onFailed: onFailed)
              : ColoredBox(
                  color: colors.card,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      child: Text(
                        AppLocalizations.of(context).coverNone,
                        textAlign: TextAlign.center,
                        style: AppTypography.callout.style(colors.secondary),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
