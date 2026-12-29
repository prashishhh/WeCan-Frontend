import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/feedback/press_feedback.dart';

/// Makes a card, row or icon tappable with the app's press feedback, a
/// focus ring for keyboards, and one label for screen readers.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.longPressLabel,
    this.label,
    this.selected,
    this.radius = 0,
    super.key,
  });

  /// Null while it cannot be pressed.
  final VoidCallback? onTap;

  /// A shortcut to something that can be reached another way as well. Screen
  /// readers offer it as an action named [longPressLabel].
  final VoidCallback? onLongPress;
  final String? longPressLabel;
  final Widget child;

  /// Replaces the child's own text for screen readers. Needed when the
  /// child shows only an icon or a photo.
  final String? label;

  /// For tabs and choices; null for plain actions.
  final bool? selected;

  /// Corners of the focus ring, matching the child's.
  final double radius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  var _pressed = false;
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final onLongPress = widget.onLongPress;
    final longPressLabel = widget.longPressLabel;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: widget.onTap == null ? false : null,
        selected: widget.selected,
        label: label,
        customSemanticsActions: longPressLabel == null || onLongPress == null
            ? null
            : {CustomSemanticsAction(label: longPressLabel): onLongPress},
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: onLongPress,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          focusColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: PressFeedback(
            pressed: _pressed,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                border:
                    _focused &&
                        FocusManager.instance.highlightMode ==
                            FocusHighlightMode.traditional
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      )
                    : null,
              ),
              child: label == null
                  ? widget.child
                  : ExcludeSemantics(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
