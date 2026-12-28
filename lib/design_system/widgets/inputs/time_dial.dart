import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';

/// A ring to turn with one finger, for choosing among a few lengths of
/// time. A full turn is the longest one, and the ring stops only at
/// [stops]. For the navy panel.
///
/// Screen readers get a slider with the same steps.
class TimeDial extends StatefulWidget {
  const TimeDial({
    required this.stops,
    required this.value,
    required this.onChanged,
    required this.size,
    required this.label,
    required this.describe,
    required this.child,
    super.key,
  });

  /// From the shortest to the longest.
  final List<int> stops;
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  /// What the dial is for, read aloud by screen readers.
  final String label;

  /// Says one of [stops] in words.
  final String Function(int stop) describe;

  /// Stands in the middle of the ring.
  final Widget child;

  static const _stroke = 18.0;

  /// The share of the radius, from the outside, that reacts to a finger.
  /// The middle is left to scrolling.
  static const _band = 0.45;

  @override
  State<TimeDial> createState() => _TimeDialState();
}

class _TimeDialState extends State<TimeDial> {
  bool _isOnRing(Offset position) {
    final radius = widget.size / 2;
    final distance = (position - Offset(radius, radius)).distance;
    return distance > radius * (1 - TimeDial._band);
  }

  void _turnTo(Offset position, {required bool isStart}) {
    final radius = widget.size / 2;
    final from = position - Offset(radius, radius);
    // Clockwise from the top, from 0 to 1.
    final turn = (math.atan2(from.dx, -from.dy) / (2 * math.pi)) % 1.0;
    final longest = widget.stops.last;
    double distanceTo(int stop) {
      final apart = (stop / longest - turn).abs();
      return math.min(apart, 1 - apart);
    }

    final nearest = widget.stops.reduce(
      (a, b) => distanceTo(b) < distanceTo(a) ? b : a,
    );
    // A finger that slips over the top must not jump from the shortest to
    // the longest time or back.
    final isJump = (nearest - widget.value).abs() * 2 > longest;
    if (nearest == widget.value || (isJump && !isStart)) return;
    _choose(nearest);
  }

  void _choose(int stop) {
    AppHaptics.selection();
    widget.onChanged(stop);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final stops = widget.stops;
    final index = stops.indexOf(widget.value);
    final next = index + 1 < stops.length ? stops[index + 1] : null;
    final previous = index > 0 ? stops[index - 1] : null;
    return Semantics(
      slider: true,
      label: widget.label,
      value: widget.describe(widget.value),
      increasedValue: next == null ? null : widget.describe(next),
      decreasedValue: previous == null ? null : widget.describe(previous),
      onIncrease: next == null ? null : () => _choose(next),
      onDecrease: previous == null ? null : () => _choose(previous),
      excludeSemantics: true,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          _RingDrag: GestureRecognizerFactoryWithHandlers<_RingDrag>(
            () => _RingDrag(isOnRing: _isOnRing),
            (drag) => drag
              ..dragStartBehavior = DragStartBehavior.down
              ..onStart = (details) {
                _turnTo(details.localPosition, isStart: true);
              }
              ..onUpdate = (details) {
                _turnTo(details.localPosition, isStart: false);
              },
          ),
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: widget.value / stops.last),
          duration: AppMotion.reduced(context)
              ? Duration.zero
              : AppMotion.normal,
          curve: AppMotion.standard,
          builder: (context, fraction, child) => TimeRing(
            fraction: fraction,
            size: widget.size,
            stroke: TimeDial._stroke,
            color: colors.onFeature,
            track: colors.featureTrack,
            knob: colors.midnight,
            child: child!,
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

/// A drag that begins on the ring belongs to the ring at once. Otherwise
/// the page would scroll away under the finger.
class _RingDrag extends PanGestureRecognizer {
  _RingDrag({required this.isOnRing});

  final bool Function(Offset position) isOnRing;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      isOnRing(event.localPosition) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
