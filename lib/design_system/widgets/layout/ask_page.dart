import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// How a line of help on an [AskPage] is meant.
enum HintTone { quiet, strong, good, bad }

/// A sentence that helps with an answer. Anything but [HintTone.quiet] is
/// read aloud when it appears.
class AskHint extends StatelessWidget {
  const AskHint(this.text, {this.tone = HintTone.quiet, super.key});

  final String text;
  final HintTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (tone) {
      HintTone.quiet => AppPanelColors.of(context).secondary,
      HintTone.strong => scheme.onSurface,
      HintTone.good => AppStatusColors.of(context).success,
      HintTone.bad => scheme.error,
    };
    return Semantics(
      liveRegion: tone != HintTone.quiet,
      child: Text(
        text,
        style: tone == HintTone.quiet
            ? AppTypography.callout.style(color)
            : AppTypography.callout.withWeight(FontWeight.w600).style(color),
      ),
    );
  }
}

/// One question on a plain page: the way out, the question in large words,
/// what can be answered, and one button at the lower edge that stays above
/// the keyboard. What does not fit between them scrolls.
class AskPage extends StatelessWidget {
  const AskPage({
    required this.onBack,
    required this.children,
    this.title,
    this.hint,
    this.isStep = false,
    this.step,
    this.later,
    this.buttonLabel,
    this.isDanger = false,
    this.isBusy = false,
    this.onDone,
    this.note,
    this.subtitle,
    this.second,
    super.key,
  });

  /// Whether the round button leads back to the page before. It closes the
  /// page otherwise.
  final bool isStep;

  /// Null while it cannot be left.
  final VoidCallback? onBack;

  /// Which one of a few questions this is, such as "2 of 5".
  final String? step;

  /// A word in the upper corner that puts the questions off.
  final ({String label, VoidCallback onTap})? later;

  /// Null when the first of [children] says it.
  final String? title;
  final Widget? hint;

  /// Each one sets its own side margins with [PageInset].
  final List<Widget> children;

  /// Null leaves the button out.
  final String? buttonLabel;

  /// Whether the button takes something away for good.
  final bool isDanger;
  final bool isBusy;

  /// Null while the answer cannot be taken.
  final VoidCallback? onDone;

  /// Goes on where the title ends, in the quiet colour.
  final String? subtitle;

  /// What the button leads to, right above it.
  final String? note;

  /// Another way on, below the button.
  final ({String label, VoidCallback onTap})? second;

  static const _maxBarScale = 1.3;
  static const _largeText = 1.5;
  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final subtitle = this.subtitle;
    final hint = this.hint;
    final buttonLabel = this.buttonLabel;
    final note = switch (this.note) {
      final text? => Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.subheadline.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
      null => null,
    };
    // Large words leave no room for it above the button.
    final noteScrolls = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final second = this.second;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxBarScale,
              child: _bar(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  top: AppSpacing.medium,
                  bottom: AppSpacing.large,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null)
                      PageInset(
                        child: Semantics(
                          header: true,
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: _maxTitleScale,
                            child: Text.rich(
                              TextSpan(
                                text: title,
                                children: [
                                  if (subtitle != null)
                                    TextSpan(
                                      text: '\n$subtitle',
                                      style: AppTypography.largeTitle.style(
                                        AppPanelColors.of(context).secondary,
                                      ),
                                    ),
                                ],
                              ),
                              style: AppTypography.largeTitle.style(
                                Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (hint != null) ...[
                      const SizedBox(height: AppSpacing.extraSmall),
                      PageInset(child: hint),
                    ],
                    if (title != null || hint != null)
                      const SizedBox(height: AppSpacing.large),
                    ...children,
                    if (noteScrolls && note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.large),
                        child: PageInset(child: note),
                      ),
                  ],
                ),
              ),
            ),
            if (buttonLabel != null || second != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.smallMedium,
                ),
                child: PageInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.small,
                    children: [
                      if (!noteScrolls) ?note,
                      if (buttonLabel != null)
                        WeCanButton(
                          label: buttonLabel,
                          kind: isDanger
                              ? WeCanButtonKind.danger
                              : WeCanButtonKind.primary,
                          loading: isBusy,
                          onPressed: onDone,
                        ),
                      if (second != null)
                        WeCanButton(
                          label: second.label,
                          kind: WeCanButtonKind.tonal,
                          onPressed: isBusy ? null : second.onTap,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final step = this.step;
    final later = this.later;
    final onBack = this.onBack;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.extraSmall,
      ),
      child: Row(
        children: [
          RoundIconButton(
            icon: isStep ? AppIcons.back : AppIcons.close,
            label: isStep ? strings.backLabel : strings.close,
            onTap: () => onBack?.call(),
          ),
          Expanded(
            child: step == null
                ? const SizedBox.shrink()
                : Text(
                    step,
                    textAlign: TextAlign.center,
                    style: AppTypography.subheadline
                        .withWeight(FontWeight.w600)
                        .style(AppPanelColors.of(context).secondary),
                  ),
          ),
          if (later != null)
            Pressable(
              onTap: later.onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTapTarget,
                  minHeight: AppSpacing.minTapTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    later.label,
                    style: AppTypography.subheadline
                        .withWeight(FontWeight.w600)
                        .style(Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
            )
          else if (step != null)
            // Keeps the step in the middle.
            const SizedBox(width: AppSpacing.minTapTarget),
        ],
      ),
    );
  }
}
