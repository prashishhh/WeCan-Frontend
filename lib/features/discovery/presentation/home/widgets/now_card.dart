import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';

/// WE CAN NOW on the home page: an invitation to say "I'm free", or the
/// person's own session with a ring that empties as its time runs out.
class NowCard extends ConsumerWidget {
  const NowCard({
    required this.session,
    required this.ownPhoto,
    required this.text,
    required this.onOpen,
    super.key,
  });

  /// Null when the person is not free right now.
  final NowSession? session;
  final String? ownPhoto;
  final DiscoveryText text;
  final ValueChanged<HomeDestination> onOpen;

  static const _ring = 116.0;

  /// With large text or on a narrow phone the ring gives some of its room
  /// to the words.
  static const _smallRing = 88.0;
  static const _narrowPhone = 350.0;
  static const _largeText = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentTimeProvider);
    final colors = AppPanelColors.of(context);
    // A session that ran out while the page was open is over.
    final open = session?.isOpenAt(now) ?? false ? session : null;
    final face = open?.status == NowStatus.matched
        ? open?.matchedPhoto
        : ownPhoto;
    final content = _content(open, now);
    final isTight =
        MediaQuery.textScalerOf(context).scale(1) >= _largeText ||
        MediaQuery.sizeOf(context).width < _narrowPhone;
    final ring = TimeRing(
      fraction: open?.ringAt(now) ?? 0,
      size: isTight ? _smallRing : _ring,
      color: colors.onFeature,
      track: colors.featureTrack,
      child: LayoutBuilder(
        builder: (context, box) =>
            Avatar(photo: face, size: box.biggest.shortestSide),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.mediumLarge),
      decoration: BoxDecoration(
        color: colors.feature,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.strings.nowName,
                  style: AppTypography.footnote
                      .withWeight(FontWeight.w600)
                      .style(colors.onFeatureSecondary),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    content.title,
                    style: AppTypography.title1
                        .withWeight(FontWeight.w700)
                        .style(colors.onFeature),
                  ),
                ),
                const SizedBox(height: AppSpacing.extraSmall),
                Text(
                  content.detail,
                  style: AppTypography.subheadline.style(
                    colors.onFeatureSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                _NowButton(
                  label: content.button,
                  onTap: () => onOpen(content.destination),
                ),
              ],
            ),
          ),
          if (open == null)
            ring
          else
            // The button may lead to the chat or to the invitations. The
            // ring always leads to the session, where it can be ended.
            Pressable(
              onTap: () => onOpen(const NowDestination()),
              label: text.strings.nowManage,
              radius: AppRadius.pill,
              child: ring,
            ),
        ],
      ),
    );
  }

  ({String title, String detail, String button, HomeDestination destination})
  _content(NowSession? session, DateTime now) {
    final strings = text.strings;
    if (session == null) {
      return (
        title: strings.nowQuestion,
        detail: strings.nowInvite,
        button: strings.nowStart,
        destination: const NowDestination(),
      );
    }
    switch (session.status) {
      case NowStatus.matched:
        final name = session.matchedName;
        return (
          title: name == null
              ? strings.nowMeetingSomeone
              : strings.nowMeeting(name),
          detail: strings.nowChatOpen,
          button: strings.nowOpenChat,
          destination: const MatchChatDestination(),
        );
      case NowStatus.paused:
        return (
          title: strings.nowPaused,
          detail: strings.nowPausedBody,
          button: strings.nowManage,
          destination: const NowDestination(),
        );
      case NowStatus.active:
        final left = text.timeLeft(session.leftAt(now));
        final category = session.category;
        final waiting = session.waitingInvitations;
        return (
          title: strings.nowUntil(text.time(session.endsAt)),
          detail: category == null
              ? left
              : strings.nowLeftWithCategory(category, left),
          button: waiting > 0
              ? strings.nowInvitations(waiting)
              : strings.nowManage,
          destination: waiting > 0
              ? const InvitationsDestination()
              : const NowDestination(),
        );
    }
  }
}

/// A white pill on the navy panel, the same in light and dark mode.
class _NowButton extends StatelessWidget {
  const _NowButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.smallMedium,
        ),
        decoration: ShapeDecoration(
          color: colors.onFeature,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(colors.feature),
        ),
      ),
    );
  }
}
