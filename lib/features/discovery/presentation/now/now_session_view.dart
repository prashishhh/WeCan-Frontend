import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_heading.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';

/// The person's own open session: the time left, who sees it, and how to
/// hide or end it.
class NowSessionView extends StatelessWidget {
  const NowSessionView({
    required this.own,
    required this.session,
    required this.now,
    required this.text,
    required this.isBusy,
    required this.onOpenInvitations,
    required this.onOpenChat,
    required this.onSeeOthers,
    required this.onPause,
    required this.onResume,
    required this.onEnd,
    required this.onClose,
    super.key,
  });

  final OwnNow own;
  final NowSession session;
  final DateTime now;
  final DiscoveryText text;
  final bool isBusy;
  final VoidCallback onOpenInvitations;
  final VoidCallback onOpenChat;
  final VoidCallback onSeeOthers;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEnd;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final waiting = session.waitingInvitations;
    final category = session.category;
    final isActive = session.status == NowStatus.active;
    return NowLayout(
      onClose: onClose,
      actions: [
        switch (session.status) {
          NowStatus.matched => WeCanButton(
            label: strings.nowOpenChat,
            kind: WeCanButtonKind.onFeature,
            onPressed: onOpenChat,
          ),
          NowStatus.paused => WeCanButton(
            label: strings.nowResume,
            kind: WeCanButtonKind.onFeature,
            loading: isBusy,
            onPressed: onResume,
          ),
          NowStatus.active when waiting > 0 => WeCanButton(
            label: strings.nowInvitations(waiting),
            kind: WeCanButtonKind.onFeature,
            onPressed: onOpenInvitations,
          ),
          NowStatus.active => WeCanButton(
            label: strings.nowSeeOthers,
            kind: WeCanButtonKind.onFeature,
            onPressed: onSeeOthers,
          ),
        },
        if (isActive && waiting > 0)
          WeCanButton(
            label: strings.nowSeeOthers,
            kind: WeCanButtonKind.onFeatureQuiet,
            onPressed: onSeeOthers,
          ),
        if (session.status == NowStatus.matched)
          WeCanButton(
            label: strings.nowResume,
            kind: WeCanButtonKind.onFeatureQuiet,
            loading: isBusy,
            onPressed: onResume,
          ),
        Row(
          spacing: AppSpacing.small,
          children: [
            if (isActive)
              Expanded(
                child: WeCanButton(
                  label: strings.nowPause,
                  kind: WeCanButtonKind.onFeatureQuiet,
                  onPressed: isBusy ? null : onPause,
                ),
              ),
            Expanded(
              child: WeCanButton(
                label: strings.nowEnd,
                kind: WeCanButtonKind.onFeatureQuiet,
                onPressed: isBusy ? null : onEnd,
              ),
            ),
          ],
        ),
      ],
      children: [
        TimeRing(
          fraction: session.ringAt(now),
          size: NowLayout.ringSize(context),
          stroke: TimeRing.wideStroke,
          color: colors.onFeature,
          track: colors.featureTrack,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.smallMedium),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      text.timeLeft(session.leftAt(now)),
                      style: AppTypography.title2.style(colors.onFeature),
                    ),
                    Text(
                      strings.nowEnds(text.time(session.endsAt)),
                      style: AppTypography.callout.style(
                        colors.onFeatureSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        switch (session.status) {
          NowStatus.matched => NowHeading(
            titleStyle: AppTypography.poster,
            title: switch (session.matchedName) {
              final name? => strings.nowMeeting(name),
              null => strings.nowMeetingSomeone,
            },
            lines: [strings.nowMatchedBody],
          ),
          NowStatus.paused => NowHeading(
            titleStyle: AppTypography.poster,
            title: strings.nowPaused,
            detail: category,
            lines: [strings.nowPausedBody],
          ),
          NowStatus.active => NowHeading(
            titleStyle: AppTypography.poster,
            title: strings.nowUntil(text.time(session.endsAt)),
            detail: category,
            lines: [
              if (own.choices.note.isNotEmpty) own.choices.note,
              nowAudienceText(own.choices.audience, own.area, strings),
            ],
          ),
        },
      ],
    );
  }
}
