import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// A large number on the navy panel, with less and more beside it. A tap on
/// the number types another one.
class NumberStepper extends StatefulWidget {
  const NumberStepper({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.caption,
    required this.fewerLabel,
    required this.moreLabel,
    required this.onChanged,
    this.step = 1,
    super.key,
  });

  final int value;
  final int min;
  final int max;

  /// Read aloud with the number.
  final String label;

  /// Under the number, such as what it counts.
  final String caption;
  final String fewerLabel;
  final String moreLabel;
  final int step;

  /// Called with a number from [min] to [max].
  final ValueChanged<int> onChanged;

  @override
  State<NumberStepper> createState() => _NumberStepperState();
}

class _NumberStepperState extends State<NumberStepper> {
  late final _text = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode();

  static const _button = 60.0;
  static const _maxScale = 1.3;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_leaveField);
  }

  @override
  void didUpdateWidget(NumberStepper old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus) _text.text = '${widget.value}';
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Shows the number that counts, when what was typed is outside the range.
  void _leaveField() {
    if (!_focus.hasFocus) _text.text = '${widget.value}';
  }

  void _typed(String text) {
    final number = int.tryParse(text);
    if (number == null) return;
    widget.onChanged(number.clamp(widget.min, widget.max));
  }

  /// Goes to the next full step, so 60 follows 50 and also 55.
  void _change(int direction) {
    final step = widget.step;
    final next = direction > 0
        ? (widget.value ~/ step + 1) * step
        : ((widget.value - 1) ~/ step) * step;
    _focus.unfocus();
    AppHaptics.selection();
    widget.onChanged(next.clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Row(
        children: [
          _stepButton('−', widget.fewerLabel, -1, widget.value > widget.min),
          Expanded(
            child: Column(
              children: [
                Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    keyboardAppearance: Brightness.dark,
                    cursorColor: colors.onFeature,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter('${widget.max}'.length),
                    ],
                    onChanged: _typed,
                    style: AppTypography.dial.style(colors.onFeature),
                    decoration: const InputDecoration(
                      filled: false,
                      isCollapsed: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                Text(
                  widget.caption,
                  textAlign: TextAlign.center,
                  style: AppTypography.footnote.style(
                    colors.onFeatureSecondary,
                  ),
                ),
              ],
            ),
          ),
          _stepButton('+', widget.moreLabel, 1, widget.value < widget.max),
        ],
      ),
    );
  }

  Widget _stepButton(
    String sign,
    String label,
    int direction,
    bool isPossible,
  ) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: isPossible ? () => _change(direction) : null,
      label: label,
      radius: AppRadius.pill,
      child: Container(
        width: _button,
        height: _button,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.featureTrack,
          shape: BoxShape.circle,
        ),
        child: Text(
          sign,
          style: AppTypography.title1.style(
            isPossible
                ? colors.onFeature
                : colors.onFeature.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
