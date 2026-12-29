import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// Two lines in the largest letters on navy, the first one quieter, with a
/// sentence below. Each line gets smaller to stay on one line. A button can
/// follow the sentence.
class FeatureWords extends StatelessWidget {
  const FeatureWords({
    required this.first,
    required this.second,
    required this.message,
    this.action,
    super.key,
  });

  final String first;
  final String second;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.extraLarge,
        bottom: AppSpacing.large,
      ),
      child: PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              label: '$first $second',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (words, color) in [
                    (first, colors.onFeatureSecondary),
                    (second, colors.onFeature),
                  ])
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        words,
                        textScaler: TextScaler.noScaling,
                        style: AppTypography.day.style(color),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.smallMedium),
            Text(
              message,
              style: AppTypography.callout.style(colors.onFeatureSecondary),
            ),
            if (action case final action?)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.medium),
                child: action,
              ),
          ],
        ),
      ),
    );
  }
}
