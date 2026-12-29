import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/community/community_controllers.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/community_posts/post_failure.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';
import 'package:we_can/features/registration/domain/idempotency_key.dart';

/// Writes to everybody in a community.
class WritePostPage extends ConsumerStatefulWidget {
  const WritePostPage({
    required this.communityId,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<WritePostPage> createState() => _WritePostPageState();
}

class _WritePostPageState extends ConsumerState<WritePostPage>
    with ActionRunner {
  final _words = TextEditingController();

  /// Stays the same with every attempt, so that nothing is posted twice.
  final _clientId = newIdempotencyKey();
  String? _problem;

  /// How much room is left when the count appears.
  static const _countLast = 200;
  static const _maxBarScale = 1.3;
  static const _face = 44.0;

  bool get _isEmpty => _words.text.trim().isEmpty;

  /// The backend counts UTF-16 code units, as Dart does.
  int get _left => CommunityPost.longest - _words.text.trim().length;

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
  Future<void> reload() => ref
      .read(
        itemControllerProvider(ItemRef(ItemType.community, widget.communityId))
            .notifier,
      )
      .reload();

  Future<void> _close() async {
    if (isBusy) return;
    if (!_isEmpty) {
      final strings = AppLocalizations.of(context);
      final sure = await showConfirmSheet(
        context,
        title: strings.postDiscardTitle,
        message: strings.postDiscardBody,
        confirmLabel: strings.makePlanLeave,
        cancelLabel: strings.postKeepWriting,
      );
      if (!sure || !mounted) return;
    }
    widget.onClose();
  }

  Future<void> _post() async {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.read(todayProvider));
    String? problem;
    final worked = await run(() async {
      try {
        await ref
            .read(communityPostsProvider)
            .writePost(
              widget.communityId,
              clientPostId: _clientId,
              text: _words.text.trim(),
            );
      } on AppException catch (error) {
        problem = postFailureText(
          error,
          strings,
          text: text,
          now: ref.read(clockProvider)(),
        );
        if (problem == null) rethrow;
      }
    });
    if (!worked || !mounted) return;
    if (problem != null) {
      unawaited(AppHaptics.warning());
      return setState(() => _problem = problem);
    }
    unawaited(AppHaptics.success());
    ref.invalidate(communityPostListProvider(widget.communityId));
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watchCommunity(widget.communityId);
    return PopScope(
      canPop: _isEmpty && !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: details == null
          ? CommunityPending(
              communityId: widget.communityId,
              onBack: widget.onClose,
              onSessionEnded: widget.onSessionEnded,
            )
          : _page(details.item.name),
    );
  }

  Widget _page(String community) {
    final strings = AppLocalizations.of(context);
    final secondary = AppPanelColors.of(context).secondary;
    final problem = _problem;
    final canPost = !_isEmpty && _left >= 0 && !isBusy;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxBarScale,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RoundIconButton(
                      icon: AppIcons.close,
                      label: strings.close,
                      onTap: _close,
                    ),
                    PillButton(
                      label: strings.postSend,
                      onTap: canPost ? _post : null,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.medium,
                ),
                child: PageInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.medium,
                    children: [
                      Row(
                        spacing: AppSpacing.smallMedium,
                        children: [
                          LetterFace(
                            photo: ref.watch(
                              homeControllerProvider.select(
                                (home) => home.value?.ownPhoto,
                              ),
                            ),
                            name: strings.planHostYou,
                            size: _face,
                          ),
                          Expanded(
                            child: Text(
                              strings.postTo(community),
                              style: AppTypography.callout.style(secondary),
                            ),
                          ),
                        ],
                      ),
                      _field(strings, secondary),
                      if (problem != null) AskHint(problem, tone: HintTone.bad),
                    ],
                  ),
                ),
              ),
            ),
            if (_left <= _countLast)
              PageInset(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.small,
                  ),
                  child: Text(
                    _left < 0
                        ? strings.postTooLong(-_left)
                        : strings.postLettersLeft(_left),
                    style: AppTypography.footnote.style(
                      _left < 0
                          ? Theme.of(context).colorScheme.error
                          : secondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _field(AppLocalizations strings, Color secondary) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _words,
      enabled: !isBusy,
      autofocus: true,
      minLines: 1,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      cursorColor: scheme.primary,
      style: AppTypography.title2.style(scheme.onSurface),
      onChanged: (_) => setState(() => _problem = null),
      decoration: InputDecoration(
        hintText: strings.postHint,
        hintMaxLines: 3,
        hintStyle: AppTypography.title2.style(secondary),
        filled: false,
        isCollapsed: true,
        contentPadding: const EdgeInsets.symmetric(
          vertical: AppSpacing.smallMedium,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
  }
}
