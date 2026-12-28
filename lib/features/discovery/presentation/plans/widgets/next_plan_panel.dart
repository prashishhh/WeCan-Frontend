import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/plans/plan_words.dart';

/// What comes next, large at the top of the Plans page: on the cover of an
/// event, or on navy with the face of the host.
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

  static const _withCover = 320.0;
  static const _plain = 220.0;
  static const _face = 84.0;
  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final onOpenChat = this.onOpenChat;
    final face = plan.hostPhoto?.small;
    return PhotoOr(
      source: plan.cover?.large,
      builder: (context, photo, onFailed) => GestureDetector(
        // The words are the button for screen readers. The rest of the
        // panel only reacts to a finger as well.
        onTap: onTap,
        excludeFromSemantics: true,
        child: PhotoPanel(
          photo: photo,
          onPhotoFailed: onFailed,
          minHeight: photo != null ? _withCover : _plain,
          top: plan.type == PlanType.activity && face != null
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ExcludeSemantics(
                      child: Avatar(photo: face, size: _face),
                    ),
                  ],
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Pressable(
                onTap: onTap,
                radius: AppRadius.medium,
                child: _words(context),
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
      ),
    );
  }

  Widget _words(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final detail = planDetail(plan, text.strings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.dayAndTime(plan.startsAt),
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(colors.onFeature),
        ),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTitleScale,
          child: Text(
            plan.title,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.largeTitle.style(colors.onFeature),
          ),
        ),
        Text(
          [
            planStanding(plan, PlanPeriod.current, text.strings),
            ?detail,
          ].join(' · '),
          style: AppTypography.subheadline.style(colors.onFeatureSecondary),
        ),
      ],
    );
  }
}
