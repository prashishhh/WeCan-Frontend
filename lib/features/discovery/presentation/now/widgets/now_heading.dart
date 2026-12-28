import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';

/// The large words of a WE CAN NOW page, with the lines under them.
class NowHeading extends StatelessWidget {
  const NowHeading({
    required this.title,
    this.detail,
    this.lines = const [],
    this.titleStyle = AppTypography.display,
    super.key,
  });

  final String title;

  /// Stands out under the title, such as the time that is left.
  final String? detail;
  final List<String> lines;

  /// Smaller for a question above a form.
  final AppTextStyle titleStyle;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final detail = this.detail;
    return NowInset(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          spacing: AppSpacing.small,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: titleStyle.style(colors.onFeature),
              ),
            ),
            if (detail != null)
              Text(
                detail,
                textAlign: TextAlign.center,
                style: AppTypography.callout
                    .withWeight(FontWeight.w600)
                    .style(colors.onFeature),
              ),
            for (final line in lines)
              Text(
                line,
                textAlign: TextAlign.center,
                style: AppTypography.callout.style(colors.onFeatureSecondary),
              ),
          ],
        ),
      ),
    );
  }
}
