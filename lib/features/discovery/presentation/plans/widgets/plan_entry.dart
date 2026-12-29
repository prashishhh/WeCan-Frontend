import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_entry.dart';
import 'package:we_can/features/discovery/presentation/plans/plan_words.dart';
import 'package:we_can/features/discovery/presentation/widgets/entries.dart';
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// One of the person's plans, under the title of its day. Drafts have a
/// title of their own instead.
class PlanEntry extends StatelessWidget {
  const PlanEntry({
    required this.plan,
    required this.before,
    required this.period,
    required this.text,
    required this.onTap,
    required this.onOpenChat,
    super.key,
  });

  final OwnPlan plan;

  /// The one above it in the list.
  final OwnPlan? before;
  final PlanPeriod period;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// Null while there is no chat.
  final VoidCallback? onOpenChat;

  /// With large text the chat button goes below, so words stay whole.
  static const _largeText = 1.5;

  /// The picture of a cancelled plan steps back.
  static const _cancelledOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final onOpenChat = this.onOpenChat;
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final entry = PictureEntry(
      picture: plan.status == PlanStatus.cancelled
          ? Opacity(opacity: _cancelledOpacity, child: _picture())
          : _picture(),
      words: (
        above: _isDraft(plan)
            ? text.dayAndTime(plan.startsAt)
            : text.time(plan.startsAt),
        name: plan.title,
        below: planDetail(plan, strings),
      ),
      standing: planStanding(plan, period, strings),
      onTap: onTap,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?_title(context),
        if (onOpenChat == null)
          entry
        else if (isLarge) ...[
          entry,
          const SizedBox(height: AppSpacing.smallMedium),
          PillButton(
            label: strings.plansOpenChat,
            semanticLabel: strings.plansOpenChatOf(plan.title),
            kind: PillKind.quiet,
            onTap: onOpenChat,
          ),
        ] else
          Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(child: entry),
              RoundIconButton(
                icon: AppIcons.chats,
                label: strings.plansOpenChatOf(plan.title),
                onTap: onOpenChat,
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.large),
      ],
    );
  }

  static bool _isDraft(OwnPlan plan) => plan.status == PlanStatus.draft;

  Widget? _title(BuildContext context) {
    final before = this.before;
    final isFirst =
        before == null ||
        _isDraft(before) != _isDraft(plan) ||
        (!_isDraft(plan) &&
            NepalTime.dayOf(before.startsAt) != NepalTime.dayOf(plan.startsAt));
    if (!isFirst) return null;
    return Padding(
      padding: EdgeInsets.only(
        top: before == null ? 0 : AppSpacing.small,
        bottom: AppSpacing.smallMedium,
      ),
      child: _isDraft(plan)
          ? Semantics(
              header: true,
              child: Text(
                text.strings.plansDrafts,
                style: AppTypography.title2
                    .withWeight(FontWeight.w700)
                    .style(Theme.of(context).colorScheme.onSurface),
              ),
            )
          : DayTitle(moment: plan.startsAt, text: text),
    );
  }

  Widget _picture() => switch (plan.type) {
    PlanType.activity => FacePicture(
      photo: plan.hostPhoto?.small,
      name: plan.hostName ?? plan.title,
    ),
    PlanType.event => PhotoOr(
      source: plan.cover?.small,
      builder: (context, photo, onFailed) => photo != null
          ? Photo(photo, onFailed: onFailed)
          : _DayPicture(moment: plan.startsAt, text: text),
    ),
  };
}

/// The day of an event without a cover, large on navy.
class _DayPicture extends StatelessWidget {
  const _DayPicture({required this.moment, required this.text});

  final DateTime moment;
  final DiscoveryText text;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ColoredBox(
      color: colors.feature,
      // It is a picture: the words beside it grow, this does not.
      child: MediaQuery.withNoTextScaling(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              text.shortWeekday(moment),
              style: AppTypography.footnote
                  .withWeight(FontWeight.w600)
                  .style(colors.onFeatureSecondary),
            ),
            Text(
              text.dayNumber(moment),
              style: AppTypography.poster.style(colors.onFeature),
            ),
          ],
        ),
      ),
    );
  }
}
