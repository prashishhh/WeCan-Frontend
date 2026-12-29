import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// An opportunity as a small poster: its category, a large title, who it is
/// from and when it closes.
class OpportunityCard extends StatelessWidget {
  const OpportunityCard({
    required this.opportunity,
    required this.text,
    required this.onTap,
    super.key,
  });

  final Opportunity opportunity;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const width = 304.0;
  static const _minHeight = 214.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final closesAt = opportunity.closesAt;
    final detail = AppTypography.subheadline.style(colors.onFeatureSecondary);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoPanel(
        minHeight: _minHeight,
        top: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              opportunity.category.name,
              style: AppTypography.footnote
                  .withWeight(FontWeight.w600)
                  .style(colors.onFeatureSecondary),
            ),
            const SizedBox(height: AppSpacing.extraSmall),
            Text(
              opportunity.title,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.poster.style(colors.onFeature),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text.strings.opportunityFrom(opportunity.publisher.name),
                style: detail,
              ),
              if (closesAt != null)
                Text(
                  text.strings.opportunityCloses(text.date(closesAt)),
                  style: detail,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
