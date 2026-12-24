import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Apple-style press feedback: while [pressed], the child shrinks slightly
/// and dims, then springs back.
class PressFeedback extends StatelessWidget {
  const PressFeedback({required this.pressed, required this.child, super.key});

  final bool pressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedScale(
      scale: pressed && !reduceMotion ? AppMotion.pressedScale : 1,
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      child: AnimatedOpacity(
        opacity: pressed ? AppMotion.pressedOpacity : 1,
        duration: AppMotion.fast,
        curve: AppMotion.standard,
        child: child,
      ),
    );
  }
}
