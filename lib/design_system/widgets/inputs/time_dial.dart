import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';

/// A ring to turn with one finger, for choosing among a few lengths of
/// time. A full turn is the longest one. The ring stays under the finger
/// and comes to rest at the nearest of [stops]. For the navy panel.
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

  /// The share of the radius, from the outside, that reacts to a finger.
  /// The middle is left to scrolling.
  static const _band = 0.45;

  @override
  State<TimeDial> createState() => _TimeDialState();
}

class _TimeDialState extends State<TimeDial>
    with SingleTickerProviderStateMixin {
  /// Takes the ring to a finger that landed elsewhere on it, and to a stop
  /// once the finger is gone.
  late final _settle = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: 1,
  );

  /// Where the ring is going, as a share of a full turn. Below a finger it
  /// may lie outside of what can be chosen.
  late final _target = ValueNotifier<double>(_turnOf(widget.value));

  late final _moves = Listenable.merge([_settle, _target]);

  /// How far the ring was from [_target] when it began to settle.
  var _apart = 0.0;

  /// The turn of the finger, to tell which way it moves on.
  var _finger = 0.0;
  var _isTurning = false;

  int get _longest => widget.stops.last;

  double _turnOf(int stop) => stop / _longest;

  /// Where the ring stands. Between the stops too, so that it stays under
  /// the finger.
  double get _shown {
    final rest = 1 - AppMotion.standard.transform(_settle.value);
    return (_target.value + _apart * rest).clamp(
      _turnOf(widget.stops.first),
      1.0,
    );
  }

  @override
  void didUpdateWidget(TimeDial old) {
    super.didUpdateWidget(old);
    if (!_isTurning) _goTo(_turnOf(widget.value));
  }

  @override
  void dispose() {
    _settle.dispose();
    _target.dispose();
    super.dispose();
  }

  void _goTo(double turn) {
    if (turn == _target.value) return;
    final from = _shown;
    _target.value = turn;
    _apart = from - turn;
    if (AppMotion.reduced(context)) {
      _settle.value = 1;
    } else {
      _settle.forward(from: 0);
    }
  }

  bool _isOnRing(Offset position) {
    final radius = widget.size / 2;
    final distance = (position - Offset(radius, radius)).distance;
    return distance > radius * (1 - TimeDial._band);
  }

  /// Clockwise from the top, from 0 to 1.
  double _turnAt(Offset position) {
    final radius = widget.size / 2;
    final from = position - Offset(radius, radius);
    return (math.atan2(from.dx, -from.dy) / (2 * math.pi)) % 1.0;
  }

  void _start(Offset position) {
    _isTurning = true;
    _finger = _turnAt(position);
    // The top is the longest time, not none.
    final isTop = _finger < _turnOf(widget.stops.first) / 2;
    _goTo(isTop ? _finger + 1 : _finger);
    _chooseNearest();
  }

  void _follow(Offset position) {
    final finger = _turnAt(position);
    // The shorter way round. A finger that slips over the top goes on from
    // there instead of jumping from the longest to the shortest time.
    final moved = (finger - _finger + 0.5) % 1.0 - 0.5;
    _finger = finger;
    _target.value += moved;
    _chooseNearest();
  }

  void _letGo() {
    _isTurning = false;
    _goTo(_turnOf(widget.value));
  }

  void _chooseNearest() {
    final turn = _target.value;
    final nearest = widget.stops.reduce(
      (a, b) => (_turnOf(b) - turn).abs() < (_turnOf(a) - turn).abs() ? b : a,
    );
    if (nearest != widget.value) _choose(nearest);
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
              ..onStart = ((details) => _start(details.localPosition))
              ..onUpdate = ((details) => _follow(details.localPosition))
              ..onEnd = ((_) => _letGo())
              ..onCancel = _letGo,
          ),
        },
        // Only the ring is painted again while it turns.
        child: RepaintBoundary(
          child: ListenableBuilder(
            listenable: _moves,
            builder: (context, child) => TimeRing(
              fraction: _shown,
              size: widget.size,
              stroke: TimeRing.wideStroke,
              color: colors.onFeature,
              track: colors.featureTrack,
              knob: colors.midnight,
              child: child!,
            ),
            child: RepaintBoundary(child: Center(child: widget.child)),
          ),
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
