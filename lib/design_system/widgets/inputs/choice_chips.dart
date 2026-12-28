import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// A row of words that scrolls sideways, for choosing one of them.
class ChoiceChips<T> extends StatefulWidget {
  const ChoiceChips({
    required this.label,
    required this.options,
    required this.chosen,
    required this.onTap,
    this.inset = AppSpacing.screenEdge,
    this.onPanel = false,
    super.key,
  });

  /// Says what is being chosen, for screen readers.
  final String label;

  /// Each value with the word that stands for it.
  final List<(T, String)> options;

  /// Null when nothing is chosen.
  final T? chosen;

  /// Called for every tap, also on the chosen one.
  final ValueChanged<T> onTap;

  /// The space before the first and after the last word.
  final double inset;

  /// Whether the row stands on the navy panel, where it is a little larger,
  /// or else on the plain page.
  final bool onPanel;

  @override
  State<ChoiceChips<T>> createState() => _ChoiceChipsState<T>();
}

class _ChoiceChipsState<T> extends State<ChoiceChips<T>> {
  final _chosenKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // An earlier choice may stand outside the screen, where nobody would
    // know about it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chosen = _chosenKey.currentContext;
      if (chosen != null) Scrollable.ensureVisible(chosen, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: widget.label,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: widget.inset),
      child: Row(
        spacing: AppSpacing.small,
        children: [
          for (final (value, label) in widget.options)
            _Chip(
              key: value == widget.chosen ? _chosenKey : null,
              label: label,
              isChosen: value == widget.chosen,
              onPanel: widget.onPanel,
              onTap: () {
                AppHaptics.selection();
                widget.onTap(value);
              },
            ),
        ],
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.isChosen,
    required this.onPanel,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isChosen;
  final bool onPanel;
  final VoidCallback onTap;

  /// On the page a chip looks smaller than the area that reacts to a tap.
  static const _pageHeight = 40.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final (fill, chosenFill, word, chosenWord) = onPanel
        ? (
            colors.featureTrack,
            colors.onFeature,
            colors.onFeature,
            colors.feature,
          )
        : (colors.card, scheme.onSurface, scheme.onSurface, scheme.surface);
    final height = onPanel ? AppSpacing.minTapTarget : _pageHeight;
    return Pressable(
      onTap: onTap,
      selected: isChosen,
      radius: AppRadius.pill,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: (AppSpacing.minTapTarget - height) / 2,
        ),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.small,
          ),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: isChosen ? chosenFill : fill,
            shape: const StadiumBorder(),
          ),
          child: Text(
            label,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(isChosen ? chosenWord : word),
          ),
        ),
      ),
    );
  }
}
