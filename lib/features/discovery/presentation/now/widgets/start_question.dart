import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/start_layout.dart';

/// A question above its choices in the steps of "I'm free".
class StartQuestion extends StatelessWidget {
  const StartQuestion(this.question, {this.hint, super.key});

  final String question;

  /// How it may be answered, such as "optional".
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final hint = this.hint;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.large,
        bottom: AppSpacing.smallMedium,
      ),
      child: StartInset(
        child: Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: question,
                  style: AppTypography.title3.style(colors.onFeature),
                ),
                if (hint != null)
                  TextSpan(
                    text: '  $hint',
                    style: AppTypography.subheadline.style(
                      colors.onFeatureSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
