import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';

/// One step of a [PlanButtons] row. Without [onTap] it cannot be pressed.
typedef PlanAction = ({String label, VoidCallback? onTap});

/// The steps at the lower edge of a plan: one that matters most, others
/// below it, one in plain words, and a small sentence.
class PlanButtons extends StatelessWidget {
  const PlanButtons({
    required this.colors,
    this.isBusy = false,
    this.main,
    this.isMainQuiet = false,
    this.second,
    this.pair,
    this.text,
    this.isTextDanger = false,
    this.tip,
    super.key,
  });

  final PlanColors colors;

  /// Whether something is being sent. Nothing else starts meanwhile.
  final bool isBusy;
  final PlanAction? main;

  /// For a step that goes back on something, or leads elsewhere.
  final bool isMainQuiet;

  /// One step below [main], as wide.
  final PlanAction? second;
  final (PlanAction, PlanAction)? pair;
  final PlanAction? text;

  /// Whether [text] takes something away for good.
  final bool isTextDanger;
  final String? tip;

  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final main = this.main;
    final second = this.second;
    final pair = this.pair;
    final text = this.text;
    final tip = this.tip;
    final quiet = colors.isOnNavy
        ? WeCanButtonKind.onFeatureQuiet
        : WeCanButtonKind.tonal;
    Widget button(PlanAction step, WeCanButtonKind kind) => WeCanButton(
      label: step.label,
      kind: kind,
      onPressed: isBusy ? null : step.onTap,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.small,
      children: [
        if (main != null)
          WeCanButton(
            label: main.label,
            kind: isMainQuiet || main.onTap == null
                ? quiet
                : colors.isOnNavy
                ? WeCanButtonKind.onFeature
                : WeCanButtonKind.primary,
            loading: isBusy,
            onPressed: main.onTap,
          ),
        if (second != null) button(second, quiet),
        if (pair case (final first, final second))
          if (MediaQuery.textScalerOf(context).scale(1) >= _largeText) ...[
            button(first, quiet),
            button(second, quiet),
          ] else
            Row(
              spacing: AppSpacing.small,
              children: [
                Expanded(child: button(first, quiet)),
                Expanded(child: button(second, quiet)),
              ],
            ),
        if (text != null)
          button(
            text,
            isTextDanger
                ? WeCanButtonKind.dangerText
                : colors.isOnNavy
                ? WeCanButtonKind.onFeatureText
                : WeCanButtonKind.text,
          ),
        if (tip != null)
          Text(
            tip,
            textAlign: TextAlign.center,
            style: AppTypography.footnote.style(colors.quiet),
          ),
      ],
    );
  }
}
