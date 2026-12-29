import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Which way a card left.
enum SwipeSide { left, right }

/// Moves the front card of a deck from outside, for the buttons below it.
class SwipeController {
  _SwipeLayersState? _state;

  /// Whether a card is flying away, and the buttons have to wait.
  bool get isLeaving => _state?._isLeaving ?? false;

  /// Lets the front card leave as if a finger had thrown it.
  void leave(SwipeSide side) => _state?._leave(side);
}

/// A card that follows the finger, with the next one faintly behind it.
///
/// Only the card moves; what stands around it stays, so the buttons are
/// always where they were. With "reduce motion" on a card leaves at once.
class SwipeLayers extends StatefulWidget {
  const SwipeLayers({
    required this.controller,
    required this.front,
    required this.frontKey,
    required this.onLeft,
    this.next,
    this.nextKey,
    super.key,
  });

  final SwipeController controller;

  /// The keys let a card keep its picture when it moves to the front.
  final Widget front;
  final Object frontKey;
  final Widget? next;
  final Object? nextKey;

  /// Called once the front card is off the screen. The next card has to be
  /// the front one when this returns.
  final ValueChanged<SwipeSide> onLeft;

  @override
  State<SwipeLayers> createState() => _SwipeLayersState();
}

class _SwipeLayersState extends State<SwipeLayers>
    with SingleTickerProviderStateMixin {
  /// How far the front card is from its place, in widths of the card.
  late final _shift = AnimationController.unbounded(vsync: this);
  var _isLeaving = false;
  var _width = 1.0;

  /// A card leaves when it was pulled this far or thrown this fast.
  static const _far = 0.3;
  static const _fast = 1.6;

  /// Far enough for the corner of a tilted card.
  static const _outside = 1.3;
  static const _tilt = 0.12;
  static const _faint = 0.28;

  late final _nextOpacity = _shift.drive(
    Animatable<double>.fromCallback(
      (shift) => (_faint + (1 - _faint) * shift.abs()).clamp(_faint, 1.0),
    ),
  );

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(SwipeLayers old) {
    super.didUpdateWidget(old);
    widget.controller._state = this;
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _shift.dispose();
    super.dispose();
  }

  Future<void> _leave(SwipeSide side) async {
    if (_isLeaving) return;
    _isLeaving = true;
    if (!AppMotion.reduced(context)) {
      await _shift
          .animateTo(
            side == SwipeSide.right ? _outside : -_outside,
            duration: AppMotion.normal,
            curve: Curves.easeOut,
          )
          .orCancel
          .catchError((Object _) {}, test: (error) => error is TickerCanceled);
    }
    if (!mounted) return;
    widget.onLeft(side);
    // In the same frame as the next card, so the old one never comes back.
    _shift.value = 0;
    _isLeaving = false;
  }

  void _onEnd(DragEndDetails end) {
    if (_isLeaving) return;
    final speed = (end.primaryVelocity ?? 0) / _width;
    final shift = _shift.value;
    if (speed.abs() > _fast && speed.sign == shift.sign ||
        shift.abs() > _far && speed.abs() <= _fast) {
      _leave(shift > 0 ? SwipeSide.right : SwipeSide.left);
      return;
    }
    _shift.animateWith(SpringSimulation(AppMotion.release, shift, 0, speed));
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.next;
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        return ClipRect(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) {
              if (!_isLeaving) _shift.stop();
            },
            onHorizontalDragUpdate: (moved) {
              if (!_isLeaving) _shift.value += moved.primaryDelta! / _width;
            },
            onHorizontalDragEnd: _onEnd,
            onHorizontalDragCancel: () => _onEnd(DragEndDetails()),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (next != null)
                  KeyedSubtree(
                    key: ValueKey(widget.nextKey),
                    child: _layer(next, isFront: false),
                  ),
                KeyedSubtree(
                  key: ValueKey(widget.frontKey),
                  child: _layer(widget.front, isFront: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Both layers have the same parts, so a card keeps them on its way to
  /// the front.
  Widget _layer(Widget card, {required bool isFront}) => ExcludeSemantics(
    excluding: !isFront,
    child: AnimatedBuilder(
      animation: _shift,
      builder: (context, child) => Transform(
        alignment: Alignment.bottomCenter,
        transform: isFront
            ? (Matrix4.translationValues(_shift.value * _width, 0, 0)
                ..rotateZ(_shift.value * _tilt))
            : Matrix4.identity(),
        child: child,
      ),
      child: FadeTransition(
        opacity: isFront ? kAlwaysCompleteAnimation : _nextOpacity,
        child: RepaintBoundary(child: card),
      ),
    ),
  );
}
