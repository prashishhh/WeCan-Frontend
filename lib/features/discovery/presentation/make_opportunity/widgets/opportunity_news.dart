import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/widgets/step_words.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// Says on a midnight page what happened, such as "Our team is checking it".
class OpportunityNews extends StatelessWidget {
  const OpportunityNews({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
    this.closeLabel,
    super.key,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onClose;

  /// A second button that closes the page, next to the one in the corner.
  final String? closeLabel;

  /// The part of the page above the words.
  static const _above = 6;

  @override
  Widget build(BuildContext context) {
    final closeLabel = this.closeLabel;
    return QuestionLayout(
      isFirst: true,
      onBack: onClose,
      nextLabel: actionLabel,
      onNext: onAction,
      second: closeLabel == null ? null : (label: closeLabel, onTap: onClose),
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height / _above),
        Semantics(liveRegion: true, child: StepTitle(title)),
        const SizedBox(height: AppSpacing.small),
        PageInset(
          child: Text(
            message,
            style: AppTypography.body.style(
              AppPanelColors.of(context).onFeatureSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
