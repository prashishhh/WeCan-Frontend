import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';

/// The place of the first rows while they load: words beside a [face].
class PeopleSkeleton extends StatelessWidget {
  const PeopleSkeleton({
    required this.face,
    required this.rows,
    this.hasFaceFirst = false,
    super.key,
  });

  /// The size of the round faces.
  final double face;
  final int rows;
  final bool hasFaceFirst;

  static const _button = 40.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.medium),
    child: Skeleton(
      label: AppLocalizations.of(context).homeLoading,
      child: Column(
        spacing: hasFaceFirst ? AppSpacing.mediumLarge : AppSpacing.extraLarge,
        children: [for (var row = 0; row < rows; row++) _row()],
      ),
    ),
  );

  Widget _row() {
    final picture = SkeletonBox(width: face, height: face, radius: face / 2);
    final words = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.smallMedium,
        children: [
          const SkeletonBox(width: 180, height: 26, radius: AppRadius.small),
          const SkeletonBox(width: 120, height: 14, radius: AppRadius.small),
          if (!hasFaceFirst)
            const SkeletonBox(width: 96, height: _button, radius: _button / 2),
        ],
      ),
    );
    return Row(
      spacing: AppSpacing.medium,
      children: hasFaceFirst ? [picture, words] : [words, picture],
    );
  }
}
