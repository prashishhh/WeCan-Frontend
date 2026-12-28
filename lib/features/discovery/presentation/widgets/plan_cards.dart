import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// The person's next plan, large: on its cover, or on navy without one.
class NextPlanCard extends StatelessWidget {
  const NextPlanCard({
    required this.plan,
    required this.text,
    required this.onTap,
    super.key,
  });

  final OwnPlan plan;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const _withCover = 400.0;
  static const _plain = 220.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoOr(
        source: plan.cover?.large,
        builder: (context, photo, onFailed) => PhotoPanel(
          photo: photo,
          onPhotoFailed: onFailed,
          minHeight: photo != null ? _withCover : _plain,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text.dayAtTime(plan.startsAt),
                style: AppTypography.callout
                    .withWeight(FontWeight.w600)
                    .style(colors.onFeature),
              ),
              const SizedBox(height: AppSpacing.extraSmall),
              Text(
                plan.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.display.style(colors.onFeature),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A later plan, small: when, what, and the host's face or the cover.
class LaterPlanCard extends StatelessWidget {
  const LaterPlanCard({
    required this.plan,
    required this.text,
    required this.onTap,
    super.key,
  });

  final OwnPlan plan;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const _picture = 48.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final picture = (plan.hostPhoto ?? plan.cover)?.small;
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.mediumLarge),
        decoration: BoxDecoration(
          color: colors.card,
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
                    text.dayAtTime(plan.startsAt),
                    style: AppTypography.subheadline.style(colors.secondary),
                  ),
                  Text(
                    plan.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title3.style(scheme.onSurface),
                  ),
                ],
              ),
            ),
            if (picture != null) Avatar(photo: picture, size: _picture),
          ],
        ),
      ),
    );
  }
}
