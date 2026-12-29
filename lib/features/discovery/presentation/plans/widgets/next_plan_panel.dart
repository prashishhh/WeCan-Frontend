import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_day.dart';
import 'package:we_can/features/discovery/presentation/plans/plan_words.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// What comes next, large at the top of the Plans page. It looks like the
/// page it leads to: an activity on navy with the face of its host, an
/// event with its cover above the words.
class NextPlanPanel extends StatelessWidget {
  const NextPlanPanel({
    required this.plan,
    required this.text,
    required this.onTap,
    required this.onOpenChat,
    super.key,
  });

  final OwnPlan plan;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// Null while there is no chat.
  final VoidCallback? onOpenChat;

  static const _cover = 210.0;
  static const _face = 96.0;
  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final onOpenChat = this.onOpenChat;
    final colors = PlanColors.of(context, plan.type);
    return PhotoOr(
      source: plan.cover?.large,
      builder: (context, photo, onFailed) => GestureDetector(
        // The words are the button for screen readers. The rest of the
        // panel only reacts to a finger as well.
        onTap: onTap,
        excludeFromSemantics: true,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.isOnNavy ? colors.background : colors.card,
            borderRadius: BorderRadius.circular(AppRadius.extraLarge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (photo != null)
                SizedBox(
                  height: _cover,
                  child: Photo(photo, onFailed: onFailed),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.mediumLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Pressable(
                      onTap: onTap,
                      radius: AppRadius.medium,
                      child: _words(colors),
                    ),
                    if (onOpenChat != null) ...[
                      const SizedBox(height: AppSpacing.medium),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: PillButton(
                          label: strings.plansOpenChat,
                          semanticLabel: strings.plansOpenChatOf(plan.title),
                          kind: PillKind.onFeature,
                          onTap: onOpenChat,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _words(PlanColors colors) {
    final isActivity = plan.type == PlanType.activity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.smallMedium,
          children: [
            Expanded(
              child: PlanDay(
                day: text.bigDay(plan.startsAt),
                time: text.time(plan.startsAt),
                dayColor: colors.quiet,
                timeColor: colors.link,
              ),
            ),
            if (isActivity)
              LetterFace(
                photo: plan.hostPhoto?.small,
                name: plan.hostName ?? plan.title,
                size: _face,
                isOnNavy: true,
              ),
          ],
        ),
        SizedBox(height: isActivity ? AppSpacing.large : AppSpacing.small),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTitleScale,
          child: Text(
            plan.title,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.title1
                .withWeight(FontWeight.w700)
                .style(colors.words),
          ),
        ),
        Text(
          nextPlanLine(plan, text.strings),
          style: AppTypography.subheadline.style(colors.quiet),
        ),
      ],
    );
  }
}
