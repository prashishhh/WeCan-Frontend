import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A ring around [child] that shows how much time is left, clockwise from
/// the top. It is WE CAN's sign for being free right now.
class TimeRing extends StatelessWidget {
  const TimeRing({
    required this.fraction,
    required this.size,
    required this.color,
    required this.track,
    required this.child,
    this.stroke = 8,
    this.gap = 6,
    this.knob,
    super.key,
  });

  /// For a large ring with words in it, and for one that can be turned.
  static const wideStroke = 20.0;

  /// 0 is empty, 1 is full.
  final double fraction;
  final double size;
  final Color color;

  /// The part of the ring that is not filled.
  final Color track;
  final double stroke;

  /// Space between the ring and [child].
  final double gap;
  final Widget child;

  /// Colour of a dot at the end of the ring, which shows that the ring can
  /// be turned. Null when it only tells the time.
  final Color? knob;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _TimeRingPainter(
        fraction: fraction,
        stroke: stroke,
        track: track,
        color: color,
        knob: knob,
      ),
      child: Padding(padding: EdgeInsets.all(stroke + gap), child: child),
    ),
  );
}

class _TimeRingPainter extends CustomPainter {
  const _TimeRingPainter({
    required this.fraction,
    required this.stroke,
    required this.track,
    required this.color,
    required this.knob,
  });

  final double fraction;
  final double stroke;
  final Color track;
  final Color color;
  final Color? knob;

  static const _knobShare = 0.26;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, paint);
    if (fraction <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * math.min(fraction, 1),
      false,
      paint..color = color,
    );
    final knob = this.knob;
    if (knob == null) return;
    final angle = math.pi * 2 * math.min(fraction, 1);
    canvas.drawCircle(
      center + Offset(math.sin(angle), -math.cos(angle)) * radius,
      stroke * _knobShare,
      Paint()..color = knob,
    );
  }

  @override
  bool shouldRepaint(_TimeRingPainter old) =>
      old.fraction != fraction ||
      old.stroke != stroke ||
      old.track != track ||
      old.color != color ||
      old.knob != knob;
}
