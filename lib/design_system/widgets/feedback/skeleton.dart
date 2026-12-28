import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Lets the [SkeletonBox]es in [child] breathe while a page loads, and says
/// so once to screen readers. With "reduce motion" on they stay still.
class Skeleton extends StatefulWidget {
  const Skeleton({required this.label, required this.child, super.key});

  /// Read aloud instead of the boxes.
  final String label;
  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  static const _faint = 0.45;
  static const _breath = Duration(milliseconds: 1300);

  late final _controller = AnimationController(vsync: this, duration: _breath);
  late final _opacity = _controller.drive(Tween<double>(begin: 1, end: _faint));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: FadeTransition(opacity: _opacity, child: widget.child),
        ),
      ),
    ),
  );
}

/// The place of something that is still loading.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    required this.height,
    required this.radius,
    this.width,
    super.key,
  });

  final double height;

  /// Null fills the width.
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width ?? double.infinity,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppPanelColors.of(context).card,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}
