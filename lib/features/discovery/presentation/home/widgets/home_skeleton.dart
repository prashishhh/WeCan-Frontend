import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/features/discovery/presentation/widgets/activity_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/person_card.dart';

/// The outline of the home page while it loads, so nothing jumps when the
/// content arrives.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  static const _cards = 3;

  @override
  Widget build(BuildContext context) => Skeleton(
    label: AppLocalizations.of(context).homeLoading,
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.medium,
        children: [
          _inset(const SkeletonBox(width: 150, height: 40, radius: 12)),
          _inset(
            const SkeletonBox(
              height: AppSpacing.minTapTarget,
              radius: AppSpacing.large,
            ),
          ),
          _inset(const SkeletonBox(height: 190, radius: AppRadius.extraLarge)),
          _row(width: 112, height: AppSpacing.minTapTarget),
          _inset(const SkeletonBox(width: 120, height: 24, radius: 8)),
          _row(width: PersonCard.width, height: 160),
          _inset(const SkeletonBox(width: 120, height: 24, radius: 8)),
          _row(width: ActivityCard.width, height: 150),
        ],
      ),
    ),
  );

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    child: child,
  );

  Widget _row({required double width, required double height}) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(left: AppSpacing.screenEdge),
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            for (var card = 0; card < _cards; card++)
              SkeletonBox(width: width, height: height, radius: AppRadius.card),
          ],
        ),
      );
}
