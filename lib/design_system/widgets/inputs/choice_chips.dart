import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';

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
            WordChip(
              key: value == widget.chosen ? _chosenKey : null,
              label: label,
              isChosen: value == widget.chosen,
              onPanel: widget.onPanel,
              onTap: () => widget.onTap(value),
            ),
        ],
      ),
    ),
  );
}
