import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_face.dart';

/// The person's own time, in a navy bar that stays at the lower edge while
/// the list scrolls: an invitation to say "I'm free", or how their session
/// stands with what they can do about it.
class NowDock extends StatelessWidget {
  const NowDock({
    required this.session,
    required this.cancelledWith,
    required this.ownPhoto,
    required this.now,
    required this.text,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onMoreTime,
    required this.onEnd,
    required this.onOpenChat,
    super.key,
  });

  /// Null while the person is not free.
  final NowSession? session;

  /// Whose plan with the person was cancelled just now.
  final NowPerson? cancelledWith;
  final String? ownPhoto;
  final DateTime now;
  final DiscoveryText text;
  final VoidCallback onStart;

  /// The changes are null while one is on its way.
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onMoreTime;
  final VoidCallback? onEnd;
  final ValueChanged<NowMatch> onOpenChat;

  static const _face = 60.0;
  static const _radius = 42.0;
  static const _padding = 10.0;

  /// More would leave no room for the list above it.
  static const _maxTextScale = 1.6;
  static const _largeText = 1.2;

  /// What even the shortest word gets, in letters.
  static const _shortestShare = 4;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final session = this.session;
    if (session == null) {
      return _bar(
        context,
        photo: ownPhoto,
        title: strings.nowQuestion,
        detail: strings.nowDockInvite,
        main: PillButton(
          label: strings.nowStart,
          kind: PillKind.onFeature,
          onTap: onStart,
        ),
      );
    }
    final left = text.timeLeft(session.leftAt(now));
    final match = session.match;
    final cancelledWith = this.cancelledWith;
    final quiet = [(strings.nowEnd, onEnd)];
    if (session.details.longerLengths.isNotEmpty) {
      quiet.insert(0, (strings.nowMoreTime, onMoreTime));
    }
    return switch (session.status) {
      NowStatus.active => _bar(
        context,
        photo: ownPhoto,
        fraction: session.ringAt(now),
        title: strings.nowDockUntil(text.time(session.endsAt)),
        detail: left,
        below: [
          ...quiet.take(quiet.length - 1),
          (strings.nowPause, onPause),
          quiet.last,
        ],
      ),
      NowStatus.paused => _bar(
        context,
        photo: ownPhoto,
        fraction: session.ringAt(now),
        title: cancelledWith == null
            ? strings.nowHidden
            : strings.nowPlanCancelled(cancelledWith.name),
        detail: strings.nowHiddenLeft(
          cancelledWith == null ? strings.nowHiddenBody : strings.nowHidden,
          left,
        ),
        below: [
          (
            cancelledWith == null ? strings.nowContinue : strings.nowResume,
            onResume,
          ),
          ...quiet,
        ],
      ),
      NowStatus.matched => _bar(
        context,
        photo: match?.person.photo?.small,
        fraction: session.ringAt(now),
        title: match == null
            ? strings.nowMeetingSomeone
            : strings.nowDockMeeting(match.person.name),
        detail: left,
        main: match == null
            ? null
            : PillButton(
                label: strings.nowOpenChat,
                kind: PillKind.onFeature,
                onTap: () => onOpenChat(match),
              ),
        below: [(strings.nowResume, onResume), ...quiet],
        tip: strings.nowSafetyTip,
      ),
    };
  }

  Widget _bar(
    BuildContext context, {
    required String? photo,
    required String title,
    required String detail,
    double fraction = 0,
    Widget? main,
    List<(String, VoidCallback?)> below = const [],
    String? tip,
  }) {
    final colors = AppPanelColors.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Container(
        padding: const EdgeInsets.all(_padding),
        decoration: BoxDecoration(
          color: colors.feature,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: [
            Row(
              spacing: AppSpacing.smallMedium,
              children: [
                ExcludeSemantics(
                  child: NowFace(
                    photo: photo,
                    fraction: fraction,
                    size: _face,
                    onPanel: true,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.headline.style(colors.onFeature),
                      ),
                      Text(
                        detail,
                        style: AppTypography.footnote.style(
                          colors.onFeatureSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ?main,
              ],
            ),
            if (below.isNotEmpty) _buttons(context, below),
            if (tip != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.extraSmall),
                child: Text(
                  tip,
                  textAlign: TextAlign.center,
                  style: AppTypography.footnote.style(
                    colors.onFeatureSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// One row that fills the bar, where longer words get more of it. With
  /// large text the buttons may need two rows.
  Widget _buttons(BuildContext context, List<(String, VoidCallback?)> below) {
    final isTight = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final buttons = [
      for (final (label, onTap) in below)
        PillButton(
          label: label,
          kind: PillKind.onFeatureQuiet,
          onTap: onTap,
          isWide: !isTight,
        ),
    ];
    if (isTight) {
      return Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: buttons,
      );
    }
    return Row(
      spacing: AppSpacing.small,
      children: [
        for (final button in buttons)
          Expanded(flex: button.label.length + _shortestShare, child: button),
      ],
    );
  }
}
