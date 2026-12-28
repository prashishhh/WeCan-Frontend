import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// One step of a few questions, such as "I'm free" or making a plan:
/// midnight blue in light and dark mode, the
/// way back at the top and the button at the lower edge. What does not fit
/// between them scrolls.
class QuestionLayout extends StatelessWidget {
  const QuestionLayout({
    required this.children,
    required this.isFirst,
    required this.onBack,
    required this.onNext,
    this.title,
    this.nextLabel,
    this.second,
    super.key,
  });

  /// Each one sets its own side margins with [QuestionInset], so a row can
  /// reach the edges.
  final List<Widget> children;

  /// The first step is closed, the others lead back.
  final bool isFirst;
  final VoidCallback onBack;

  /// Null while something is missing.
  final VoidCallback? onNext;

  /// A small line at the top, such as which step this is.
  final String? title;

  /// "Next" when null.
  final String? nextLabel;

  /// Another way on, below the button.
  final ({String label, VoidCallback onTap})? second;

  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final title = this.title;
    final second = this.second;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPanelColors.of(context).midnight,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: isFirst ? AppIcons.close : AppIcons.back,
                      label: isFirst ? strings.close : strings.backLabel,
                      onPhoto: true,
                      onTap: onBack,
                    ),
                    if (title != null) ...[
                      Expanded(
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: _maxTitleScale,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: AppTypography.subheadline
                                .withWeight(FontWeight.w600)
                                .style(AppPanelColors.of(context).onFeature),
                          ),
                        ),
                      ),
                      // Keeps the title in the middle.
                      const SizedBox(width: AppSpacing.minTapTarget),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.medium,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.medium,
                ),
                child: QuestionInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.small,
                    children: [
                      WeCanButton(
                        label: nextLabel ?? strings.nowNext,
                        kind: onNext == null
                            ? WeCanButtonKind.onFeatureQuiet
                            : WeCanButtonKind.onFeature,
                        onPressed: onNext,
                      ),
                      if (second != null)
                        WeCanButton(
                          label: second.label,
                          kind: WeCanButtonKind.onFeatureQuiet,
                          onPressed: second.onTap,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The side margins of [QuestionLayout], with a readable width on a tablet.
class QuestionInset extends StatelessWidget {
  const QuestionInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}
