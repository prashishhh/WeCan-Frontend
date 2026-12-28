import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A short row of cards that scrolls sideways and stops with a card at the
/// screen's edge. For a handful of cards: all of them are built at once, so
/// every card gets the height of the tallest, at any text size.
class CardRail extends StatelessWidget {
  const CardRail({required this.cardWidth, required this.children, super.key});

  final double cardWidth;
  final List<Widget> children;

  static const _gap = AppSpacing.smallMedium;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    physics: _SnapPhysics(
      step: cardWidth + _gap,
      parent: const BouncingScrollPhysics(),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          for (final child in children)
            SizedBox(width: cardWidth, child: child),
        ],
      ),
    ),
  );
}

/// Ends each scroll at the start of a card.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.step, super.parent});

  final double step;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    // Where the scroll would stop on its own, moved to the nearest card.
    final free = super.createBallisticSimulation(position, velocity);
    final end = free?.x(double.infinity) ?? position.pixels;
    final target =
        ((end.isFinite ? end : position.pixels) / step).round() * step;
    final stop = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((stop - position.pixels).abs() < 0.5) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      stop,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}
