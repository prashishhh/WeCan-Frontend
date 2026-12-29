import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// The one question of a midnight page, in large words.
class StepTitle extends StatelessWidget {
  const StepTitle(this.words, {super.key});

  final String words;

  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) => PageInset(
    child: Semantics(
      header: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: Text(
          words,
          style: AppTypography.display.style(
            AppPanelColors.of(context).onFeature,
          ),
        ),
      ),
    ),
  );
}

/// A small sentence that helps with an answer on a midnight page.
class StepHelp extends StatelessWidget {
  const StepHelp(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => PageInset(
    child: Text(
      words,
      style: AppTypography.footnote.style(
        AppPanelColors.of(context).onFeatureSecondary,
      ),
    ),
  );
}
