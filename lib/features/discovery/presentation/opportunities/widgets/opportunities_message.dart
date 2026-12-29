import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// Says in the place of the list why there is nothing, and what can help.
class OpportunitiesMessage extends StatelessWidget {
  const OpportunitiesMessage({
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final Widget? action;

  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxTitleScale,
            child: Text(
              title,
              style: AppTypography.title1.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          message,
          style: AppTypography.body.style(AppPanelColors.of(context).secondary),
        ),
        if (action != null) ...[
          const SizedBox(height: AppSpacing.medium),
          action,
        ],
      ],
    );
  }
}

/// Stands in for the first entries while they load.
class OpportunitiesSkeleton extends StatelessWidget {
  const OpportunitiesSkeleton({required this.label, super.key});

  /// Read aloud instead of the boxes.
  final String label;

  static const _entries = 4;
  static const _face = 72.0;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: PageInset(
      child: Skeleton(
        label: label,
        child: Column(
          spacing: AppSpacing.extraLarge,
          children: [
            for (var i = 0; i < _entries; i++)
              const Row(
                spacing: AppSpacing.medium,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.small,
                      children: [
                        FractionallySizedBox(
                          widthFactor: 0.45,
                          child: SkeletonBox(
                            height: 14,
                            radius: AppRadius.small,
                          ),
                        ),
                        SkeletonBox(height: 28, radius: AppRadius.small),
                        FractionallySizedBox(
                          widthFactor: 0.65,
                          child: SkeletonBox(
                            height: 14,
                            radius: AppRadius.small,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SkeletonBox(
                    height: _face,
                    width: _face,
                    radius: AppRadius.pill,
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
