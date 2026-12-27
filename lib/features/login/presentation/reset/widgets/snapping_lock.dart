import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The picture on "Password changed!": a padlock with the WE CAN eyes
/// whose shackle snaps shut.
///
/// [progress] runs from 0 to 1. The open lock pops in, its shackle drops
/// and clicks shut with a small squash and a burst of short lines, then the
/// lock blinks and smiles.
///
/// It draws a handful of fixed shapes, so it stays light on any phone; the
/// paths are built once and only transformed per frame.
class SnappingLock extends CustomPainter {
  SnappingLock({
    required this.progress,
    required this.body,
    required this.shackle,
    required this.face,
    required this.spark,
  }) : _fill = Paint()..color = body,
       _eyes = Paint()..color = face,
       _smile = Paint()
         ..color = face
         ..style = PaintingStyle.stroke
         ..strokeWidth = 5.5
         ..strokeCap = StrokeCap.round,
       _shackle = Paint()
         ..color = shackle
         ..style = PaintingStyle.stroke
         ..strokeWidth = 17
         ..strokeCap = StrokeCap.round;

  final double progress;

  /// Colours of the lock's body, its shackle, its eyes and the burst.
  final Color body;
  final Color shackle;
  final Color face;
  final Color spark;

  final Paint _fill;
  final Paint _eyes;
  final Paint _smile;
  final Paint _shackle;

  /// The layout the picture is drawn in; it scales to fit any box.
  static const _design = Size(240, 240);

  static final _body = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-60, -38, 120, 98),
    const Radius.circular(28),
  );

  /// The shackle, with its right leg's foot at the origin so it can swing
  /// open around that leg.
  static final _loop = Path()
    ..moveTo(-60, 0)
    ..lineTo(-60, -30)
    ..arcToPoint(const Offset(0, -30), radius: const Radius.circular(30))
    ..lineTo(0, 0);

  double _phase(double start, double end, [Curve curve = Curves.linear]) =>
      curve.transform(((progress - start) / (end - start)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / _design.width,
      size.height / _design.height,
    );
    final pop = _phase(0, .22, Curves.easeOutBack);
    if (pop <= 0) return;
    final shut = _phase(.3, .5, Curves.easeInCubic);
    final impact = math.sin(math.pi * _phase(.5, .64));
    final squash = 1 + .1 * impact;

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2 + 24 * scale)
      ..scale(scale * pop)
      ..save()
      ..scale(squash, 1 / squash);

    // The shackle lifts and swings open, then drops into the body.
    canvas
      ..save()
      ..translate(30, -30 - 36 * (1 - shut))
      ..rotate(-.55 * (1 - shut))
      ..drawPath(_loop, _shackle)
      ..restore()
      ..drawRRect(_body, _fill);
    _face(canvas);
    canvas.restore();

    _burst(canvas, _phase(.5, .8));
    canvas.restore();
  }

  /// Tall eyes that blink once after the click, then turn into smiles.
  void _face(Canvas canvas) {
    final blink = math.sin(math.pi * _phase(.62, .7));
    final smile = _phase(.72, .82, Curves.easeOut);
    for (final x in [-18.0, 18.0]) {
      if (smile == 0) {
        final height = 20 * (1 - blink).clamp(.15, 1.0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 10), width: 11, height: height),
            const Radius.circular(6),
          ),
          _eyes,
        );
      } else {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 15), width: 20, height: 18),
          math.pi * 1.1,
          math.pi * .8 * smile,
          false,
          _smile,
        );
      }
    }
  }

  /// Short lines bursting out from the lock as it clicks shut.
  void _burst(Canvas canvas, double t) {
    if (t <= 0 || t >= 1) return;
    final paint = Paint()
      ..color = spark.withValues(alpha: 1 - t)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final reach = 86 + 34 * Curves.easeOut.transform(t);
    final length = 16 * (1 - t);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + math.pi / 8;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final center = const Offset(0, 6);
      canvas.drawLine(
        center + direction * reach,
        center + direction * (reach + length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SnappingLock oldDelegate) =>
      progress != oldDelegate.progress ||
      body != oldDelegate.body ||
      shackle != oldDelegate.shackle ||
      face != oldDelegate.face ||
      spark != oldDelegate.spark;
}
