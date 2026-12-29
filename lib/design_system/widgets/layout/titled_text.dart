import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// A short title with a sentence that explains it.
class TitledText extends StatelessWidget {
  const TitledText({required this.title, required this.body, super.key});

  final String title;
  final String body;

  static const _maxTitleScale = 1.6;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.extraSmall,
    children: [
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTitleScale,
        child: Text(
          title,
          style: AppTypography.title2.style(
            Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      Text(
        body,
        style: AppTypography.body.style(AppPanelColors.of(context).secondary),
      ),
    ],
  );
}
