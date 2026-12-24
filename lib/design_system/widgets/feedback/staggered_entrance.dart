import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// Lays [children] out in a column that enters once, when first shown: each
/// child fades in while rising a few points, slightly after the one before.
/// It never replays on rebuild. With "reduce motion" on, children only fade.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    super.key,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  static const _staggered = AppMotion.entranceMaxStaggered;

  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.entrance + AppMotion.entranceStagger * (_staggered - 1),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _progress(int index) {
    final total = _controller.duration!.inMicroseconds;
    final step = AppMotion.entranceStagger.inMicroseconds;
    final start = step * index.clamp(0, _staggered - 1) / total;
    final end = start + AppMotion.entrance.inMicroseconds / total;
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end.clamp(0.0, 1.0), curve: AppMotion.standard),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.crossAxisAlignment,
      children: [
        for (final (index, child) in widget.children.indexed)
          _EntranceItem(
            progress: _progress(index),
            offset: reduced ? 0 : AppMotion.entranceOffset,
            child: child,
          ),
      ],
    );
  }
}

class _EntranceItem extends StatelessWidget {
  const _EntranceItem({
    required this.progress,
    required this.offset,
    required this.child,
  });

  final Animation<double> progress;
  final double offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Transitions repaint without rebuilding the child on every frame.
    final faded = FadeTransition(opacity: progress, child: child);
    if (offset == 0) return faded;
    return AnimatedBuilder(
      animation: progress,
      child: faded,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, offset * (1 - progress.value)),
        child: child,
      ),
    );
  }
}
