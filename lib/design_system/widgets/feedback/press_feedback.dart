import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Apple-style press feedback: while [pressed], the child shrinks slightly
/// and dims; on release it springs back. With "reduce motion" on, it only
/// dims.
class PressFeedback extends StatefulWidget {
  const PressFeedback({required this.pressed, required this.child, super.key});

  final bool pressed;
  final Widget child;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback>
    with SingleTickerProviderStateMixin {
  /// 0 is at rest, 1 fully pressed. Unbounded so the spring can overshoot.
  late final _press = AnimationController.unbounded(vsync: this);

  @override
  void didUpdateWidget(PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressed == oldWidget.pressed) return;
    if (widget.pressed) {
      _press.animateTo(1, duration: AppMotion.fast, curve: AppMotion.standard);
    } else if (AppMotion.reduced(context)) {
      _press.animateTo(0, duration: AppMotion.fast, curve: AppMotion.standard);
    } else {
      _press.animateWith(
        SpringSimulation(AppMotion.release, _press.value, 0, _press.velocity),
      );
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  /// Driven straight from the controller: no widget rebuilds while it
  /// animates, only repaints.
  late final _opacity = _press.drive(
    _Lerp(1, AppMotion.pressedOpacity, clamp: true),
  );
  late final _scale = _press.drive(_Lerp(1, AppMotion.pressedScale));

  @override
  Widget build(BuildContext context) {
    final child = FadeTransition(opacity: _opacity, child: widget.child);
    if (AppMotion.reduced(context)) return child;
    return ScaleTransition(scale: _scale, child: child);
  }
}

/// Maps press progress (0 at rest, 1 pressed) to a value.
class _Lerp extends Animatable<double> {
  _Lerp(this.rest, this.pressed, {this.clamp = false});

  final double rest;
  final double pressed;
  final bool clamp;

  @override
  double transform(double t) =>
      rest + (pressed - rest) * (clamp ? t.clamp(0.0, 1.0) : t);
}
