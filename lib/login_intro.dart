import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

class LoginIntro extends StatefulWidget {
  const LoginIntro({super.key, required this.child});

  final Widget child;

  @override
  State<LoginIntro> createState() => _LoginIntroState();
}

class _LoginIntroState extends State<LoginIntro>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _finished = true;
  }

  void _finish() {
    if (mounted && !_finished) setState(() => _finished = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 240),
      child: _finished
          ? widget.child
          : ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Center(
                // The artwork occupies the middle of a 1280 x 720 canvas.
                child: SizedBox.square(
                  dimension: MediaQuery.sizeOf(context).shortestSide * .84,
                  child: Lottie.asset(
                    'assets/login_prototype/Scene.json',
                    fit: BoxFit.cover,
                    controller: _controller,
                    repeat: false,
                    onLoaded: (scene) {
                      if (!mounted || _finished) return;
                      _controller.duration = scene.duration;
                      _controller.forward().then((_) => _finish());
                    },
                    errorBuilder: (context, error, stack) {
                      debugPrint('Login intro failed to load: $error');
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _finish(),
                      );
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
            ),
    );
  }
}
