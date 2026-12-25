import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/we_can_logo.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Plays the WE CAN launch animation and lands the finished logo in a slot
/// on the screen that follows, which fades in underneath.
///
/// [builder] receives the landing slot and places it in the next screen's
/// layout; the animation measures where the slot ends up, so the logo lands
/// exactly there on every screen size. [onFinished] runs once the logo has
/// landed. With "reduce motion" on, the next screen appears at once.
class BrandIntro extends StatefulWidget {
  const BrandIntro({
    required this.builder,
    required this.background,
    this.logoHeight = 76,
    this.onFinished,
    super.key,
  });

  /// Builds the screen that follows, with the logo's landing slot in it.
  final Widget Function(BuildContext context, Widget logoSlot) builder;

  /// Colour behind the animation. It matches the phone's splash screen, so
  /// the hand-off from the splash is invisible.
  final Color background;

  /// Height of the finished logo in its landing slot.
  final double logoHeight;

  /// Runs once, when the logo has landed.
  final VoidCallback? onFinished;

  /// Length of the whole animation, matching design/logo/WeCan-Launch.mp4.
  static const duration = Duration(milliseconds: 2350);

  @override
  State<BrandIntro> createState() => _BrandIntroState();
}

class _BrandIntroState extends State<BrandIntro>
    with SingleTickerProviderStateMixin {
  final _stage = GlobalKey();
  final _slot = GlobalKey();
  late final _controller = AnimationController(
    vsync: this,
    duration: BrandIntro.duration,
  );

  /// The next screen fades in over the last fifth, as the logo lands.
  late final _reveal = _controller.drive(
    CurveTween(curve: const Interval(.81, 1, curve: Curves.easeInOut)),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    } else {
      _controller.forward().whenCompleteOrCancel(_finish);
    }
  }

  void _finish() {
    if (!mounted || !_controller.isCompleted) return;
    setState(() {});
    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Returns where the landing slot sits inside the animation's stage.
  Rect? _slotRect() {
    final slot = _slot.currentContext?.findRenderObject() as RenderBox?;
    final stage = _stage.currentContext?.findRenderObject();
    if (slot == null || !slot.hasSize || stage == null) return null;
    return slot.localToGlobal(Offset.zero, ancestor: stage) & slot.size;
  }

  Widget _animatedLogo(BuildContext context, Widget? child) {
    final time = _controller.value;
    final screen = MediaQuery.sizeOf(context);
    final draw = const Interval(0, .74).transform(time);
    final land = const Interval(
      .78,
      .97,
      curve: Curves.easeInOutCubic,
    ).transform(time);
    final width = (screen.shortestSide * .42).clamp(106.0, 198.0);
    final start = Rect.fromCenter(
      center: screen.center(Offset.zero),
      width: width,
      height: width / WeCanLogo.aspectRatio,
    );
    final target = _slotRect();
    final rect = land == 0 || target == null
        ? start
        : Rect.lerp(start, target, land)!;
    return Positioned.fromRect(
      // The animated canvas is twice the mark, for the characters' jumps.
      rect: Rect.fromCenter(
        center: rect.center,
        width: rect.width * 2,
        height: rect.height * 2,
      ),
      child: CustomPaint(painter: WeCanLogo.animated(draw)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = _controller.isCompleted;
    final slot = Center(
      child: SizedBox(
        key: _slot,
        width: widget.logoHeight * WeCanLogo.aspectRatio,
        height: widget.logoHeight,
        child: done ? const CustomPaint(painter: WeCanLogo()) : null,
      ),
    );
    return ColoredBox(
      color: widget.background,
      child: Stack(
        key: _stage,
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: !done,
            child: ExcludeFocus(
              excluding: !done,
              child: IgnorePointer(
                ignoring: !done,
                child: FadeTransition(
                  opacity: _reveal,
                  child: widget.builder(context, slot),
                ),
              ),
            ),
          ),
          if (!done)
            AnimatedBuilder(animation: _controller, builder: _animatedLogo),
        ],
      ),
    );
  }
}
