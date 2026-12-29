import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/notice_sheet.dart';

/// Shows the picture the person chose, and sends it once they say so.
class UsePhotoPage extends ConsumerStatefulWidget {
  const UsePhotoPage({
    required this.photo,
    required this.onDone,
    required this.onSessionEnded,
    super.key,
  });

  final ChosenPhoto photo;

  /// Leaves the page and tells whether the picture was sent.
  final void Function({required bool wasSent}) onDone;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<UsePhotoPage> createState() => _UsePhotoPageState();
}

class _UsePhotoPageState extends ConsumerState<UsePhotoPage> with ActionRunner {
  late var _path = widget.photo.path;

  /// How much of the picture is on its way.
  final _part = ValueNotifier<double>(0);
  Completer<void>? _cancel;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void dispose() {
    _stop();
    _part.dispose();
    super.dispose();
  }

  void _stop() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onDone(wasSent: false);

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  Future<void> _send() async {
    _part.value = 0;
    final cancel = _cancel = Completer<void>();
    AppException? refusal;
    final worked = await run(() async {
      try {
        await ref
            .read(profileControllerProvider.notifier)
            .addPhoto(
              _path,
              replaces: widget.photo.replaces,
              cancel: cancel.future,
              onSent: (part) {
                if (mounted) _part.value = part;
              },
            );
      } on AppException catch (error) {
        if (!_isExplainedHere(error)) rethrow;
        refusal = error;
      }
    });
    _cancel = null;
    if (!mounted) return;
    if (refusal case final refusal?) return _explain(refusal);
    if (!worked) return;
    unawaited(AppHaptics.success());
    widget.onDone(wasSent: true);
  }

  static bool _isExplainedHere(AppException error) =>
      error.failure == AppFailure.cancelled ||
      const {
        'limit_reached',
        'photo_not_readable',
        'photo_too_large',
        'photo_too_small',
        'photos_unavailable',
        'rate_limited',
      }.contains(error.code);

  Future<void> _explain(AppException refusal) async {
    final strings = _strings;
    switch (refusal.code) {
      case 'photo_too_small':
        final again = await showConfirmSheet(
          context,
          title: strings.photoSmallTitle,
          message: strings.photoSmallBody,
          confirmLabel: strings.photoOther,
          cancelLabel: strings.notNow,
        );
        if (!mounted) return;
        again ? await _chooseOther() : widget.onDone(wasSent: false);
      case 'rate_limited':
        await showNoticeSheet(
          context,
          title: strings.photoManyTitle,
          message: strings.photoManyBody,
        );
        if (mounted) widget.onDone(wasSent: false);
      case 'photo_not_readable':
        say(strings.coverNotReadable);
      case 'photo_too_large':
        say(strings.coverTooLarge);
      case 'photos_unavailable':
        say(strings.coverUnavailable);
      case 'limit_reached':
        say(strings.photosFull);
        await reload();
        if (mounted) widget.onDone(wasSent: false);
      // The person stopped it themselves.
      default:
        break;
    }
  }

  Future<void> _chooseOther() async {
    try {
      final path = await ref.read(photoPickerProvider).pick();
      if (path != null && mounted) setState(() => _path = path);
    } on AppException {
      if (mounted) say(_strings.coverNotReadable);
    }
  }

  void _leave() => isBusy ? _stop() : widget.onDone(wasSent: false);

  static const _ring = 64.0;
  static const _stroke = 6.0;
  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    // Kept while the picture is on its way, also when no page below needs it.
    ref.listen(profileControllerProvider, (_, _) {});
    final strings = _strings;
    final colors = AppPanelColors.of(context);
    return PopScope(
      canPop: !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stop();
      },
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: colors.midnight,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.medium,
                      vertical: AppSpacing.extraSmall,
                    ),
                    child: RoundIconButton(
                      icon: AppIcons.close,
                      label: strings.close,
                      onPhoto: true,
                      onTap: _leave,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenEdge,
                      vertical: AppSpacing.small,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
                      child: Semantics(
                        image: true,
                        label: strings.photoYours,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Photo(Uri.file(_path).toString()),
                            if (isBusy)
                              ColoredBox(
                                color: colors.photoButton,
                                child: Center(
                                  child: SizedBox.square(
                                    dimension: _ring,
                                    child: ValueListenableBuilder(
                                      valueListenable: _part,
                                      builder: (context, part, _) =>
                                          CircularProgressIndicator(
                                            // Turns until the first part and
                                            // while the answer is awaited.
                                            value: part <= 0 || part >= 1
                                                ? null
                                                : part,
                                            strokeWidth: _stroke,
                                            color: colors.onFeature,
                                            backgroundColor:
                                                colors.featureTrack,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.smallMedium,
                  ),
                  // The picture keeps most of the page in large text too.
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: _maxScale,
                    child: PageInset(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.small,
                        children: [
                          Semantics(
                            liveRegion: isBusy,
                            child: Text(
                              isBusy ? strings.photoSending : strings.photoTeam,
                              textAlign: TextAlign.center,
                              style: AppTypography.callout.style(
                                colors.onFeatureSecondary,
                              ),
                            ),
                          ),
                          if (!isBusy)
                            WeCanButton(
                              label: strings.photoUse,
                              kind: WeCanButtonKind.onFeature,
                              onPressed: _send,
                            ),
                          WeCanButton(
                            label: isBusy ? strings.cancel : strings.photoOther,
                            kind: WeCanButtonKind.onFeatureQuiet,
                            onPressed: isBusy ? _stop : _chooseOther,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
