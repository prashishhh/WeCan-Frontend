import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// One way on from a page of a few: a word in the dial size, and how it
/// stands in a quiet line below. The word is the button; it needs no arrow.
class WordRow extends StatelessWidget {
  const WordRow({
    required this.word,
    required this.line,
    required this.onTap,
    this.tone = WordTone.main,
    super.key,
  });

  final String word;
  final String line;
  final WordTone tone;

  /// Null while it cannot be pressed.
  final VoidCallback? onTap;

  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
        child: PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxScale,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    word,
                    style: AppTypography.dial.style(switch (tone) {
                      WordTone.main => scheme.primary,
                      WordTone.quiet => scheme.onSurface,
                      WordTone.danger => scheme.error,
                    }),
                  ),
                ),
              ),
              Text(
                line,
                style: AppTypography.callout.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How much a [WordRow] asks for.
enum WordTone { main, quiet, danger }
