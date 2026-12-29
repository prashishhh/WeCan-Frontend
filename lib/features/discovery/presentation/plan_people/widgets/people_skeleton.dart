import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';

/// Rows of people that are still loading.
class PeopleSkeleton extends StatelessWidget {
  const PeopleSkeleton({super.key});

  static const _rows = 4;

  @override
  Widget build(BuildContext context) => Skeleton(
    label: AppLocalizations.of(context).homeLoading,
    child: Column(
      children: [
        for (var row = 0; row < _rows; row++)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.mediumLarge),
            child: Row(
              spacing: AppSpacing.medium,
              children: [
                SkeletonBox(
                  width: PersonRow.face,
                  height: PersonRow.face,
                  radius: PersonRow.face / 2,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.small,
                    children: [
                      SkeletonBox(
                        width: 120,
                        height: 20,
                        radius: AppRadius.small,
                      ),
                      SkeletonBox(
                        width: 80,
                        height: 14,
                        radius: AppRadius.small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
