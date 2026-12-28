import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// A few words that need attention on a midnight page: what has to be
/// corrected, or what is good to know. Screen readers say them at once.
class PlanNotice extends StatelessWidget {
  const PlanNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.medium),
      child: QuestionInset(
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.mediumLarge,
              vertical: AppSpacing.medium,
            ),
            decoration: BoxDecoration(
              color: colors.featureTrack,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Text(
              message,
              style: AppTypography.subheadline.style(colors.onFeature),
            ),
          ),
        ),
      ),
    );
  }
}
