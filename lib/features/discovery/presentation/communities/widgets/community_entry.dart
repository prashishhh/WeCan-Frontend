import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';

/// One community in the list: what it is about, its name in large letters
/// and how many are in it.
class CommunityEntry extends StatelessWidget {
  const CommunityEntry({
    required this.community,
    required this.onTap,
    this.showsCover = false,
    super.key,
  });

  final Community community;
  final VoidCallback onTap;

  /// Whether its photo stands large above the words, for the first one of
  /// a list that has no other picture.
  final bool showsCover;

  static const _coverRatio = 5 / 3;
  static const _maxNameScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: Pressable(
        onTap: onTap,
        radius: showsCover ? AppRadius.extraLarge : AppRadius.medium,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showsCover)
              PhotoOr(
                source: community.cover?.large,
                builder: (context, photo, onFailed) => photo == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.smallMedium,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppRadius.extraLarge,
                          ),
                          child: AspectRatio(
                            aspectRatio: _coverRatio,
                            child: Photo(photo, onFailed: onFailed),
                          ),
                        ),
                      ),
              ),
            Text(
              community.category.name,
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(scheme.primary),
            ),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxNameScale,
              child: Text(
                community.name,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title1.style(scheme.onSurface),
              ),
            ),
            Text(
              AppLocalizations.of(context).communityMembers(community.members),
              style: AppTypography.subheadline.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The page while it loads: two tiles, if [hasTiles], and the first rows.
class CommunitiesSkeleton extends StatelessWidget {
  const CommunitiesSkeleton({required this.hasTiles, super.key});

  final bool hasTiles;

  static const _tile = 168.0;
  static const _rows = 3;

  @override
  Widget build(BuildContext context) => Skeleton(
    label: AppLocalizations.of(context).homeLoading,
    child: PageInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasTiles)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.extraLarge),
              child: Row(
                spacing: AppSpacing.medium,
                children: [
                  Expanded(
                    child: SkeletonBox(
                      height: _tile,
                      radius: AppRadius.extraLarge,
                    ),
                  ),
                  Expanded(
                    child: SkeletonBox(
                      height: _tile,
                      radius: AppRadius.extraLarge,
                    ),
                  ),
                ],
              ),
            ),
          for (var row = 0; row < _rows; row++)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.large),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.small,
                children: [
                  SkeletonBox(width: 70, height: 14, radius: AppRadius.small),
                  SkeletonBox(width: 220, height: 26, radius: AppRadius.small),
                  SkeletonBox(width: 90, height: 14, radius: AppRadius.small),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
