import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/category_icons.dart';

/// A community: its cover, or the icon of its category, and its name.
class CommunityCard extends StatelessWidget {
  const CommunityCard({
    required this.community,
    required this.onTap,
    super.key,
  });

  final Community community;
  final VoidCallback onTap;

  static const width = 166.0;
  static const _coverHeight = 118.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _coverHeight,
            child: PhotoOr(
              source: community.cover?.small,
              builder: (context, photo, onFailed) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: photo != null
                    ? Photo(photo, onFailed: onFailed)
                    : ColoredBox(
                        color: colors.tint,
                        child: Center(
                          child: AppIcon(
                            interestCategoryIcon(community.category),
                            size: 44,
                            color: scheme.primary,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            community.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(scheme.onSurface),
          ),
          Text(
            AppLocalizations.of(context).communityMembers(community.members),
            style: AppTypography.footnote.style(colors.secondary),
          ),
        ],
      ),
    );
  }
}
