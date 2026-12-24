import 'package:flutter/widgets.dart';
import 'package:we_can/we_can_logo.dart';

class LoginIntro extends StatefulWidget {
  const LoginIntro({super.key, required this.builder, this.logoHeight = 48});

  /// Place the supplied logo in its final position on the login screen.
  final Widget Function(Widget logo) builder;

  /// Height of the logo once it has landed.
  final double logoHeight;

  @override
  State<LoginIntro> createState() => _LoginIntroState();
}

class _LoginIntroState extends State<LoginIntro>
    with SingleTickerProviderStateMixin {
  final _stage = GlobalKey();
  final _destination = GlobalKey();
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2350),
  );
  late final _fade = _controller.drive(
    CurveTween(curve: const Interval(.81, 1, curve: Curves.easeInOut)),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Measure the actual slot so short screens and different safe areas line up.
  Rect _landingRect() {
    final box = _destination.currentContext!.findRenderObject()! as RenderBox;
    final stage = _stage.currentContext!.findRenderObject();
    return box.localToGlobal(Offset.zero, ancestor: stage) & box.size;
  }

  Widget _animateLogo(BuildContext context, Widget? child) {
    final time = _controller.value;
    final size = MediaQuery.sizeOf(context);
    final draw = const Interval(0, .74).transform(time);
    final land = const Interval(
      .78,
      .97,
      curve: Curves.easeInOutCubic,
    ).transform(time);
    final width = (size.shortestSide * .42).clamp(106.0, 198.0);
    final start = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: width,
      height: width / WeCanLogo.aspectRatio,
    );
    final rect = land == 0 ? start : Rect.lerp(start, _landingRect(), land)!;
    return Positioned.fromRect(
      // Leave room on both sides for the two characters to jump in.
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
    final page = widget.builder(
      Center(
        child: SizedBox(
          key: _destination,
          width: widget.logoHeight * WeCanLogo.aspectRatio,
          height: widget.logoHeight,
          child: done ? const CustomPaint(painter: WeCanLogo()) : null,
        ),
      ),
    );
    return ColoredBox(
      color: const Color(0xFFF5F5F7),
      child: Stack(
        key: _stage,
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: !done,
            child: IgnorePointer(
              ignoring: !done,
              child: FadeTransition(opacity: _fade, child: page),
            ),
          ),
          if (!done)
            AnimatedBuilder(animation: _controller, builder: _animateLogo),
        ],
      ),
    );
  }
}
