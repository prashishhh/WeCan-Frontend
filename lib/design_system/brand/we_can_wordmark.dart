import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Draws the "we can" lettering with two small faces that follow a finger
/// or pointer and wink when tapped. With [idle] on, the eyes also look
/// around and blink on their own.
///
/// It needs no fonts or image assets, and takes its colours from the
/// theme's brightness: ink and navy letters in light mode, pale grey and
/// light blue letters in dark mode. The box is [width] wide and adds
/// [touchPadding] above and below the artwork so the faces are easy to
/// reach. With "reduce motion" on, the faces keep their resting smile.
class WeCanWordmark extends StatefulWidget {
  const WeCanWordmark({
    required this.semanticLabel,
    this.width = 196,
    this.idle = false,
    super.key,
  }) : assert(width > 0);

  /// Width of the artwork in logical pixels.
  final double width;

  /// Name read by screen readers, such as "WE CAN".
  final String semanticLabel;

  /// Whether the eyes stay open and gently look around and blink when
  /// nobody is touching them.
  final bool idle;

  /// Length of one idle look-around, including two blinks.
  static const idleCycle = Duration(seconds: 7);

  /// Extra touch room above and below the artwork, in logical pixels.
  static const touchPadding = 12.0;

  /// Height of the artwork relative to its width.
  static const aspectRatio = 481 / 114;

  @override
  State<WeCanWordmark> createState() => _WeCanWordmarkState();
}

class _WeCanWordmarkState extends State<WeCanWordmark>
    with TickerProviderStateMixin {
  late final _attention = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 135),
    reverseDuration: const Duration(milliseconds: 210),
  );
  late final _wink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final _idle = AnimationController(
    vsync: this,
    duration: WeCanWordmark.idleCycle,
  );
  final _target = ValueNotifier(Offset.zero);
  late final _repaint = Listenable.merge([_target, _attention, _wink, _idle]);
  bool _left = true;

  /// Starts or stops the idle loop to match [WeCanWordmark.idle] and the
  /// "reduce motion" setting.
  void _syncIdle() {
    final run = widget.idle && !AppMotion.reduced(context);
    if (run && !_idle.isAnimating) {
      _idle.repeat();
    } else if (!run && _idle.isAnimating) {
      _idle
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIdle();
  }

  @override
  void didUpdateWidget(WeCanWordmark oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncIdle();
  }

  @override
  void dispose() {
    _idle.dispose();
    _attention.dispose();
    _wink.dispose();
    _target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    final palette = _Palette.of(Theme.of(context).brightness);
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        label: widget.semanticLabel,
        image: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(widget.width, constraints.maxWidth);
            final art = SizedBox(
              width: width,
              height:
                  width / WeCanWordmark.aspectRatio +
                  2 * WeCanWordmark.touchPadding,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WordmarkPainter(
                    this,
                    still: still,
                    idle: widget.idle && !still,
                    palette: palette,
                  ),
                ),
              ),
            );
            if (still) return art;

            void track(PointerEvent event) {
              _target.value = event.localPosition;
              if (!_attention.isForwardOrCompleted) _attention.forward();
            }

            return MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: track,
              onHover: track,
              onExit: (_) => _attention.reverse(),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: track,
                onPointerMove: track,
                onPointerUp: (_) => _attention.reverse(),
                onPointerCancel: (_) => _attention.reverse(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (tap) {
                    _left = tap.localPosition.dx < width / 2;
                    _wink.forward(from: 0);
                  },
                  child: art,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The wordmark's colours for one brightness. The eyes are painted in the
/// page colour so they read as holes in the letters.
final class _Palette {
  const _Palette(this.we, this.can, this.eyes);

  static _Palette of(Brightness brightness) => brightness == Brightness.dark
      ? const _Palette(
          AppColors.paleGray,
          AppColors.navyOnDark,
          AppColors.graphite,
        )
      : const _Palette(AppColors.ink, AppColors.navy, AppColors.white);

  final Color we;
  final Color can;
  final Color eyes;
}

/// Paints the letters and both faces from the coordinates of
/// design/logo/WeCan-Wordmark.svg, scaled to fit the box.
class _WordmarkPainter extends CustomPainter {
  _WordmarkPainter(
    this.state, {
    required this.still,
    required this.idle,
    required this.palette,
  }) : super(repaint: state._repaint);
  final _WeCanWordmarkState state;
  final bool still;
  final bool idle;
  final _Palette palette;

  /// Where idle eyes look at [t] (0 to 1 over one cycle), in the artwork's
  /// coordinates: a slow, uneven loop around the middle, so it never looks
  /// mechanical.
  static Offset _idleGaze(double t) {
    final a = 2 * math.pi * t;
    return const Offset(244.5, 61) +
        Offset(
          150 * math.sin(a) + 40 * math.sin(3 * a),
          28 * math.sin(2 * a + .6),
        );
  }

  /// How closed both eyes are at [t]: two quick blinks per cycle.
  static double _idleBlink(double t) {
    double pulse(double at) {
      final d = (t - at).abs() / .025;
      return d >= 1 ? 0 : math.pow(math.cos(d * math.pi / 2), 2).toDouble();
    }

    return math.max(pulse(.32), pulse(.86));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 481, size.height / 114);
    if (scale <= 0) return;
    const center = Offset(244.5, 61);
    final origin = size.center(Offset.zero) - center * scale;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    canvas.drawPath(_we, Paint()..color = palette.we);
    canvas.drawPath(_can, Paint()..color = palette.can);

    final touch = still
        ? 0.0
        : Curves.easeOut.transform(state._attention.value);
    // Idle eyes stay open; a touch takes over where they look.
    final attention = idle ? 1.0 : touch;
    final pointer = (state._target.value - origin) / scale;
    final target = idle
        ? Offset.lerp(_idleGaze(state._idle.value), pointer, touch)!
        : pointer;
    final blink = idle ? _idleBlink(state._idle.value) * (1 - touch) : 0.0;
    final t = state._wink.value;
    final wink = still ? 0.0 : math.pow(math.sin(math.pi * t), 2).toDouble();
    final pen = Paint()
      ..color = palette.eyes
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    /// Draws one face's two eyes at [a] and [b]: smiling arcs at rest, open
    /// eyes that look toward the pointer while touched, and a closed lid on
    /// the tapped side while winking.
    void face(Offset a, Offset b, bool left) {
      // Blend local gaze with the full drag so the two faces look together.
      final delta = target - (a + b) / 2;
      final sweep = target - center;
      final shift =
          (delta * (3 / math.max(72, delta.distance)) +
              sweep * (5 / math.max(180, sweep.distance))) *
          attention;
      for (final eye in [a, b]) {
        final winking = left == state._left && eye == (left ? b : a);
        final lid = math.max(winking ? wink : 0.0, blink);
        final at = eye + shift;
        final opening =
            math.max(0.0, 2 * attention - 1) * math.max(0.0, 1 - 2 * lid);
        final arc = math.max(0.0, 1 - 2 * attention) * (1 - lid);
        pen.strokeWidth = 6.2 + 2.2 * opening;
        if (opening > 0) {
          final dy = Offset(0, 5.8 * opening);
          canvas.drawLine(at - dy, at + dy, pen);
        } else {
          final r = 7.55 * arc + 6.3 * math.max(0.0, 2 * lid - 1);
          final y = at.dy + 4 * arc;
          canvas.drawPath(
            Path()
              ..moveTo(at.dx - r, y)
              ..cubicTo(
                at.dx - r * .78,
                y - 10.65 * arc,
                at.dx + r * .78,
                y - 10.65 * arc,
                at.dx + r,
                y,
              ),
            pen,
          );
        }
      }
    }

    face(const Offset(63.85, 78.9), const Offset(91.5, 78.9), true);
    face(const Offset(423.05, 34.3), const Offset(449.6, 34.3), false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WordmarkPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.still != still ||
      oldDelegate.idle != idle ||
      oldDelegate.palette != palette;

  // Letter outlines in the coordinate system of WeCan-Wordmark.svg.
  static final _we = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(6.3, 45.8)
    ..cubicTo(6.3, 26.7, 17.1, 15.2, 34.1, 15.2)
    ..cubicTo(47.2, 15.2, 53.1, 21.9, 53.1, 34.9)
    ..cubicTo(53.1, 42, 49.4, 58, 57.2, 58)
    ..cubicTo(61.7, 58, 63, 50.9, 64.2, 41.2)
    ..cubicTo(65.2, 32.9, 70.2, 27.1, 78.4, 27.1)
    ..cubicTo(86.7, 27.1, 90.6, 34.3, 92.5, 44.4)
    ..cubicTo(94, 52.5, 96.8, 58.2, 100.1, 58.2)
    ..cubicTo(104, 58.2, 105.2, 53.9, 105.2, 48.8)
    ..cubicTo(105.2, 43.6, 103.1, 38.4, 103.1, 32.4)
    ..cubicTo(103.1, 19.8, 111.3, 11.8, 124.3, 11.8)
    ..cubicTo(137.3, 11.8, 146, 20.2, 146, 34.8)
    ..cubicTo(146, 82.6, 117.8, 116.2, 74.7, 116.2)
    ..cubicTo(43.3, 116.2, 22.5, 99.5, 13.4, 74.6)
    ..cubicTo(8.7, 61.7, 6.3, 52.9, 6.3, 45.8)
    ..close()
    ..moveTo(185.2, 14.9)
    ..cubicTo(201.1, 14.9, 215.3, 24.9, 215.3, 40.3)
    ..cubicTo(215.3, 56.7, 201.8, 69.4, 176.2, 67.7)
    ..cubicTo(176.9, 73.9, 183.2, 76.7, 190.1, 76.7)
    ..cubicTo(197.3, 76.7, 201.5, 73.5, 204.4, 69)
    ..cubicTo(206.1, 66.4, 208.1, 65.4, 211.1, 65.4)
    ..cubicTo(217.6, 65.4, 220.1, 70, 220.1, 76.3)
    ..cubicTo(220.1, 96.1, 205.2, 108.3, 185.7, 108.3)
    ..cubicTo(161.8, 108.3, 145.5, 94.1, 145.5, 72.2)
    ..cubicTo(145.5, 65.5, 147.5, 55.2, 149.1, 46.9)
    ..cubicTo(152.6, 28.5, 166.4, 14.9, 185.2, 14.9)
    ..close()
    ..moveTo(171.9, 48.6)
    ..cubicTo(171.9, 43.3, 178.6, 35.3, 185.5, 35.3)
    ..cubicTo(189.6, 35.3, 192.1, 37.9, 192.1, 42.1)
    ..cubicTo(192.1, 48.2, 184.7, 52.5, 177.7, 52.5)
    ..cubicTo(173.6, 52.5, 171.9, 51.3, 171.9, 48.6)
    ..close();
  static final _can = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(290, 11.7)
    ..cubicTo(303.7, 11.7, 317.1, 17.8, 317.1, 29.8)
    ..cubicTo(317.1, 40.4, 310.4, 47.8, 302.7, 47.8)
    ..cubicTo(296.1, 47.8, 297.5, 40.5, 289.7, 40.5)
    ..cubicTo(282.1, 40.5, 276.4, 47.1, 276.4, 57.7)
    ..cubicTo(276.4, 66.3, 281.8, 70.9, 289.2, 70.9)
    ..cubicTo(299, 70.9, 300.2, 62.6, 306.4, 62.6)
    ..cubicTo(312.4, 62.6, 314.6, 68.2, 314.6, 74.7)
    ..cubicTo(314.6, 93.8, 301.9, 106.8, 281.8, 106.8)
    ..cubicTo(259, 106.8, 243.6, 89, 243.6, 63.2)
    ..cubicTo(243.6, 37.3, 264.4, 11.7, 290, 11.7)
    ..close()
    ..moveTo(321.3, 39.2)
    ..cubicTo(321.3, 26.2, 336.4, 12.9, 353.7, 12.9)
    ..cubicTo(378.7, 12.9, 390.2, 29.4, 390.2, 55.4)
    ..cubicTo(390.2, 68.8, 390.6, 75.1, 391.6, 82.5)
    ..cubicTo(393.3, 96.2, 389.2, 104, 379.5, 104)
    ..cubicTo(370.8, 104, 369.9, 95.4, 368, 95.4)
    ..cubicTo(366.6, 95.4, 361.7, 106.8, 343.5, 106.8)
    ..cubicTo(326.2, 106.8, 317.9, 98.5, 317.9, 82.5)
    ..cubicTo(317.9, 61, 330.2, 49.3, 353.8, 45.8)
    ..cubicTo(356.2, 45.4, 357.7, 45, 357.7, 43.2)
    ..cubicTo(357.7, 40.3, 354.6, 38.9, 350.8, 38.9)
    ..cubicTo(342.3, 38.9, 339.7, 48.4, 329.8, 48.4)
    ..cubicTo(324.3, 48.4, 321.3, 45.2, 321.3, 39.2)
    ..close()
    ..moveTo(341.1, 71.5)
    ..cubicTo(341.1, 66.1, 347.1, 59.8, 353.7, 59.8)
    ..cubicTo(358.7, 59.8, 362, 63.1, 362, 68)
    ..cubicTo(362, 74.2, 355.8, 79.9, 350, 79.9)
    ..cubicTo(344, 79.9, 341.1, 77.2, 341.1, 71.5)
    ..close()
    ..moveTo(393.8, 55.8)
    ..cubicTo(393.8, 23.6, 412.2, 6.1, 436.5, 6.1)
    ..cubicTo(463.4, 6.1, 483.1, 30, 483.1, 68.6)
    ..cubicTo(483.1, 90.4, 475, 104, 460.9, 104)
    ..cubicTo(449.8, 104, 444.8, 96.7, 444.8, 82.6)
    ..cubicTo(444.8, 69.4, 445.6, 57.7, 437.3, 57.7)
    ..cubicTo(429, 57.7, 429.3, 68.6, 429.3, 82.6)
    ..cubicTo(429.3, 96.2, 423.7, 104, 413.1, 104)
    ..cubicTo(395.8, 104, 394.6, 86.1, 393.8, 55.8)
    ..close();
}
