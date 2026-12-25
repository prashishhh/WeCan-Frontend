import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Paints the WE CAN mark from the three shaded paths of
/// design/logo/WeCan-Logo-Vector.pdf, in that file's coordinates.
///
/// The default constructor paints the finished mark. [WeCanLogo.animated]
/// paints the launch story at [progress] from 0 to 1: two characters drop
/// in, jump, high-five and unfold into the mark. The animated canvas is
/// twice the mark's size, leaving room for the characters to move.
class WeCanLogo extends CustomPainter {
  /// Paints the finished mark.
  const WeCanLogo() : progress = 1, _animated = false;

  /// Paints the launch animation at [progress].
  const WeCanLogo.animated(this.progress) : _animated = true;

  final bool _animated;

  /// Width of the finished mark relative to its height.
  static const aspectRatio = 886 / 506;

  /// Position in the launch animation, from 0 to 1.
  final double progress;

  static final _right = Path()
    ..moveTo(649, 392)
    ..cubicTo(674, 368, 696, 334, 721, 308)
    ..cubicTo(753, 274, 786, 259, 829, 263.7)
    ..cubicTo(869, 268, 907, 292, 930, 325)
    ..cubicTo(948, 351, 953, 374, 952.6, 408)
    ..cubicTo(952, 449, 933, 483, 907, 524)
    ..lineTo(799, 685)
    ..cubicTo(763, 737, 719, 763, 653, 761.6)
    ..cubicTo(593, 760, 548, 732, 516, 683)
    ..lineTo(466, 604.5)
    ..cubicTo(523, 616, 580, 621, 628, 594.5)
    ..cubicTo(665, 574, 697, 539, 702.6, 505)
    ..cubicTo(705.5, 486, 702.7, 472, 692, 458)
    ..cubicTo(678, 436, 662, 413, 649, 392)
    ..close();

  static Path _leftEdge() => Path()
    ..moveTo(149, 576)
    ..lineTo(85, 473)
    ..cubicTo(74, 446, 70, 420, 72.8, 388)
    ..cubicTo(72.8, 346, 87, 311, 121, 287)
    ..cubicTo(148, 266, 176, 257, 213, 261)
    ..cubicTo(255, 264, 280, 277, 307, 312)
    ..lineTo(387, 408);

  static final _middle = _leftEdge()
    ..cubicTo(429, 365, 468, 322, 523, 323.3)
    ..cubicTo(554, 323.3, 576, 335, 605, 352)
    ..cubicTo(621, 362, 636, 375, 649, 392)
    ..cubicTo(665, 412, 682, 439, 692, 458)
    ..cubicTo(667, 441, 648, 433.5, 620, 433)
    ..cubicTo(582, 432, 549, 469, 523, 512)
    ..lineTo(466, 604)
    ..lineTo(390, 714)
    ..cubicTo(364, 740, 337, 755, 306, 752.5)
    ..cubicTo(262, 750.5, 239, 725, 216, 686)
    ..close();

  static final _fold = _leftEdge()
    ..cubicTo(346, 452, 310, 508, 270, 553)
    ..cubicTo(232, 598, 211, 605, 149, 576)
    ..close();

  static final _charcoal = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(815, 263),
      const Offset(815, 762),
      const [Color(0xFF101420), Color(0xFF0E121D), Color(0xFF0A0E17)],
      const [0, .5, 1],
    );
  static final _blue = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(520, 323),
      const Offset(440, 785),
      const [Color(0xFF062B70), Color(0xFF052866), Color(0xFF06265F)],
      const [0, .52, 1],
    );
  static final _shade = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(163, 263),
      const Offset(245, 589),
      const [
        Color(0xFF062E71),
        Color(0xFF042761),
        Color(0xFF031F4E),
        Color(0xFF021739),
      ],
      const [0, .45, .77, 1],
    );

  // A round-ended mask follows each diagonal, keeping the moving tip soft.
  static Path _stroke(Offset from, Offset to, double radius) {
    final d = to - from;
    if (d == Offset.zero) {
      return Path()..addOval(Rect.fromCircle(center: from, radius: radius));
    }
    final normal = Offset(-d.dy, d.dx) * (radius / d.distance);
    return Path()
      ..moveTo(from.dx - normal.dx, from.dy - normal.dy)
      ..lineTo(to.dx - normal.dx, to.dy - normal.dy)
      ..arcToPoint(to + normal, radius: Radius.circular(radius))
      ..lineTo(from.dx + normal.dx, from.dy + normal.dy)
      ..arcToPoint(from - normal, radius: Radius.circular(radius))
      ..close();
  }

  static const _left = Offset(207, 396);
  static const _ink = Offset(816, 400);

  double _phase(double start, double end, [Curve curve = Curves.linear]) =>
      Interval(start, end, curve: curve).transform(progress);

  // Each dot lands at a slightly different time. Their second jumps meet.
  void _dot(Canvas canvas, {required bool left}) {
    final side = left ? -1.0 : 1.0;
    final lag = left ? 0.0 : .045;
    final drop = _phase(lag, .20 + lag);
    final jump = _phase(.24 + lag, .435);
    final impact = math.sin(math.pi * _phase(.435, .51));
    final rebound = _phase(.51, .65);
    final squash = math.sin(math.pi * _phase(.185 + lag, .265 + lag));
    final radius = 113 * _phase(lag, .105 + lag, Curves.easeOutCubic);
    if (radius == 0) return;

    // Keep their inside edges touching as they compress, then follow a short
    // outward arc that ends exactly at the two rounded tips of the mark.
    final stretch =
        1 + .22 * squash - .14 * impact - .12 * math.sin(math.pi * drop);
    final rx = radius * stretch;
    final ry = radius / stretch;
    final distance = 618 - 268 * drop - (350 - rx) * jump;
    final height = 275 + 365 * drop * drop - 268 * jump * (2 - jump);
    final center = Offset.lerp(
      Offset(512 + side * distance, height),
      left ? _left : _ink,
      Curves.easeOutQuad.transform(rebound),
    )!.translate(0, -42 * math.sin(math.pi * rebound));

    // The contact shadow contracts as the character leaves the ground.
    final contact = ((center.dy - 408) / 232).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, 761),
        width: 1.75 * rx * contact,
        height: 23 * contact,
      ),
      Paint()..color = const Color(0x19052866),
    );
    final position = center.translate(0, (radius - ry) * (1 - jump));
    canvas.drawOval(
      Rect.fromCenter(center: position, width: 2 * rx, height: 2 * ry),
      left ? _shade : _charcoal,
    );

    // Hold the shared smile until the faces shrink into the logo.
    final eyes =
        _phase(.05 + lag, .12 + lag) *
        (1 - _phase(.56, .645, Curves.easeInOut));
    if (eyes == 0) return;
    final smile = _phase(.395, .44, Curves.easeInOut);
    final opening = 16 * eyes * (1 - squash) * (1 - 2 * smile).clamp(0.0, 1.0);
    final arc = 15 * eyes * (2 * smile - 1).clamp(0.0, 1.0);
    final brush = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = (19 - 5 * smile) * eyes
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final gaze = .29 * (1 - rebound) * (1 - .58 * smile);
    for (final eye in [-1, 1]) {
      final at = position.translate(
        (eye * (.23 + .075 * smile) - side * gaze) * rx,
        (drop - jump - .37) * .38 * ry,
      );
      if (arc == 0) {
        final lid = Offset(0, opening);
        canvas.drawLine(at - lid, at + lid, brush);
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - arc, at.dy + arc * .45)
            ..relativeQuadraticBezierTo(arc, -2 * arc, 2 * arc, 0),
          brush,
        );
      }
    }
  }

  void _unfold(Canvas canvas) {
    // Start with two discs inside the rounded ends of the actual PDF paths.
    const bend = Offset(309, 605);
    const turn = Offset(646, 621);
    final grow = _phase(.65, .75, Curves.easeOut);
    final down = _phase(.655, .845, Curves.easeInOut);
    final join = _phase(.815, .965, Curves.easeInOut);

    canvas.save();
    if (join < 1) {
      final mask = _stroke(
        _ink,
        Offset.lerp(_ink, turn, down)!,
        113 + 47 * grow,
      );
      if (join > 0) {
        mask.addPath(
          _stroke(turn, Offset.lerp(turn, const Offset(485, 608), join)!, 134),
          Offset.zero,
        );
      }
      canvas.clipPath(mask);
    }
    canvas.drawPath(_right, _charcoal);
    canvas.restore();

    if (join < 1) {
      final mask = _stroke(
        _left,
        Offset.lerp(_left, bend, down)!,
        113 + 48 * grow,
      );
      if (join > 0) {
        mask.addPath(
          _stroke(bend, Offset.lerp(bend, const Offset(574, 427), join)!, 145),
          Offset.zero,
        );
      }
      canvas.clipPath(mask);
    }
    canvas.drawPath(_middle, _blue);
    canvas.drawPath(_fold, _shade);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / (_animated ? 1772 : 886));
    // A small compression on landing, then a soft rebound into the final mark.
    final settle = _phase(.78, 1);
    final spring = .105 * math.sin(2 * math.pi * settle) * (1 - settle);
    canvas.scale(1 + spring, 1 - spring);
    canvas.translate(-512, -511);
    if (progress < .65) {
      _dot(canvas, left: true);
      _dot(canvas, left: false);
    } else {
      _unfold(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WeCanLogo oldDelegate) =>
      progress != oldDelegate.progress || _animated != oldDelegate._animated;
}
