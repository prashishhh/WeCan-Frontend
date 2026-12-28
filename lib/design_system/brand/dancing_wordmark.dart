import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/wordmark_letters.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// The small "we can" lettering for the top of a page. The letters hop one
/// after another and both faces blink.
///
/// It dances twice when it appears, and once when it is tapped or
/// [occasion] changes, and then rests: movement that never ends would pull
/// the eye away from the page and use up the battery. With "reduce motion"
/// on, it stays still.
class DancingWordmark extends StatefulWidget {
  const DancingWordmark({
    required this.semanticLabel,
    this.width = 108,
    this.occasion,
    super.key,
  }) : assert(width > 0);

  /// Name read by screen readers, such as "WE CAN".
  final String semanticLabel;

  /// Width of the resting letters in logical pixels.
  final double width;

  /// Any value. A new one, such as freshly loaded data, starts a dance.
  final Object? occasion;

  /// One dance: 47 frames of the 24-per-second original.
  static const cycle = Duration(milliseconds: 1958);
  static const _dancesOnArrival = 2;

  @override
  State<DancingWordmark> createState() => _DancingWordmarkState();
}

class _DancingWordmarkState extends State<DancingWordmark>
    with SingleTickerProviderStateMixin {
  late final _dance = AnimationController(
    vsync: this,
    duration: DancingWordmark.cycle,
  );
  bool _arrived = false;

  void _play({int times = 1}) {
    if (_dance.isAnimating || AppMotion.reduced(context)) return;
    // It ends where it started, so 1 and 0 look the same.
    _dance
      ..value = 0
      ..repeat(count: times);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _dance
        ..stop()
        ..value = 0;
    } else if (!_arrived) {
      _play(times: DancingWordmark._dancesOnArrival);
    }
    _arrived = true;
  }

  @override
  void didUpdateWidget(DancingWordmark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.occasion != oldWidget.occasion) _play();
  }

  @override
  void dispose() {
    _dance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The tap is only for fun, so screen readers don't offer it.
        excludeFromSemantics: true,
        onTap: _play,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(
              widget.width,
              widget.width *
                  _DancingPainter.art.height /
                  _DancingPainter.art.width,
            ),
            painter: _DancingPainter(
              _dance,
              palette: WordmarkPalette.of(theme.brightness),
              eyes: theme.colorScheme.surface,
            ),
          ),
        ),
      ),
    );
  }
}

/// Where a letter is at one frame of the original animation.
typedef _Pose = ({double frame, double lift, double turn, double stretch});

/// Paints the letters with the movement of the designer's Blender file
/// "WeCan - Header Loop", keyframe by keyframe.
class _DancingPainter extends CustomPainter {
  _DancingPainter(this.dance, {required this.palette, required this.eyes})
    : super(repaint: dance);

  final Animation<double> dance;
  final WordmarkPalette palette;
  final Color eyes;

  /// The resting letters. A hopping letter leaves this box for a moment.
  static const art = Rect.fromLTRB(6.3, 6.1, 483.1, 116.2);

  static const _first = 1.0;
  static const _last = 48.0;

  static const _Pose _start = (frame: _first, lift: 0, turn: 0, stretch: 1);
  static const _Pose _end = (frame: _last, lift: 0, turn: 0, stretch: 1);

  /// How high a letter hops, in the artwork's units.
  static const _hop = 17.7;

  // Turns are in radians, clockwise. Letters hop from left to right.
  static const List<_Pose> _w = [
    _start,
    (frame: 16, lift: _hop, turn: -.1745, stretch: 1.078),
    (frame: 32, lift: 0, turn: .1745, stretch: 1),
    _end,
  ];
  static const List<_Pose> _e = [
    _start,
    (frame: 12, lift: _hop, turn: .1222, stretch: 1.099),
    _end,
  ];
  static const List<_Pose> _c = [
    _start,
    (frame: 20, lift: _hop, turn: -.1222, stretch: 1.099),
    _end,
  ];
  static const List<_Pose> _a = [
    _start,
    (frame: 28, lift: _hop, turn: .1222, stretch: 1.099),
    _end,
  ];
  static const List<_Pose> _n = [
    _start,
    (frame: 16, lift: 0, turn: .1396, stretch: 1),
    (frame: 32, lift: _hop, turn: -.1396, stretch: 1.079),
    _end,
  ];

  /// The blink: the middle frame, how many frames it takes to close, and
  /// how much of the eye is left then.
  static const _blinkAt = 22.0;
  static const _blinkFrames = 3.0;
  static const _blinkOpening = .2;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = _first + dance.value * (_last - _first);
    final we = Paint()..color = palette.we;
    final can = Paint()..color = palette.can;

    void letter(
      Path outline,
      Paint paint,
      Offset pivot,
      List<_Pose> poses, [
      List<Offset> smile = const [],
    ]) {
      final pose = _poseAt(poses, frame);
      canvas
        ..save()
        ..translate(pivot.dx, pivot.dy - pose.lift)
        ..rotate(pose.turn)
        ..scale(1, pose.stretch)
        ..translate(-pivot.dx, -pivot.dy)
        ..drawPath(outline, paint);
      for (final eye in smile) {
        _drawEye(canvas, eye, frame);
      }
      canvas.restore();
    }

    canvas
      ..save()
      ..scale(size.width / art.width)
      ..translate(-art.left, -art.top);
    letter(WordmarkLetters.w, we, const Offset(75.4, 46.4), _w, const [
      Offset(63.8, 82.4),
      Offset(91.5, 82.4),
    ]);
    letter(WordmarkLetters.e, we, const Offset(187, 59), _e);
    letter(WordmarkLetters.c, can, const Offset(290.8, 56.9), _c);
    letter(WordmarkLetters.a, can, const Offset(353.8, 64.3), _a);
    letter(WordmarkLetters.n, can, const Offset(437.3, 69.4), _n, const [
      Offset(423, 37.6),
      Offset(449.6, 37.6),
    ]);
    canvas.restore();
  }

  void _drawEye(Canvas canvas, Offset at, double frame) {
    final open = ((frame - _blinkAt).abs() / _blinkFrames).clamp(0.0, 1.0);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(1, _blinkOpening + (1 - _blinkOpening) * _ease(open))
      ..drawPath(
        _smile,
        Paint()
          ..color = eyes
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 6.2,
      )
      ..restore();
  }

  static final _smile = Path()
    ..moveTo(-7.55, .5)
    ..cubicTo(-5.9, -10.2, 5.9, -10.2, 7.55, .5);

  static _Pose _poseAt(List<_Pose> poses, double frame) {
    final next = math.max(1, poses.indexWhere((pose) => pose.frame >= frame));
    final from = poses[next - 1];
    final to = poses[next];
    final t = _ease((frame - from.frame) / (to.frame - from.frame));
    double between(double a, double b) => a + (b - a) * t;
    return (
      frame: frame,
      lift: between(from.lift, to.lift),
      turn: between(from.turn, to.turn),
      stretch: between(from.stretch, to.stretch),
    );
  }

  /// The easing between two of Blender's flat keyframes.
  static double _ease(double t) => t * t * (3 - 2 * t);

  @override
  bool shouldRepaint(_DancingPainter old) =>
      old.dance != dance || old.palette != palette || old.eyes != eyes;
}
