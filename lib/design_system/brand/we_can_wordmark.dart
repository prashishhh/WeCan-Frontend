import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/wordmark_letters.dart';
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
    final palette = WordmarkPalette.of(Theme.of(context).brightness);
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
  final WordmarkPalette palette;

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
    final we = Paint()..color = palette.we;
    final can = Paint()..color = palette.can;
    canvas
      ..drawPath(WordmarkLetters.w, we)
      ..drawPath(WordmarkLetters.e, we)
      ..drawPath(WordmarkLetters.c, can)
      ..drawPath(WordmarkLetters.a, can)
      ..drawPath(WordmarkLetters.n, can);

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
}
