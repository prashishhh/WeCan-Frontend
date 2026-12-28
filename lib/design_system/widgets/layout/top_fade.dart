import 'package:material_ui/material_ui.dart';

/// Lets [child] scroll behind the phone's clock and battery and fades it out
/// there, so they stay readable without a bar.
class TopFade extends StatelessWidget {
  const TopFade({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: FadeEdge(height: MediaQuery.paddingOf(context).top),
      ),
    ],
  );
}

/// A strip of the page's colour that fades away downwards. Touches pass
/// through it.
class FadeEdge extends StatelessWidget {
  const FadeEdge({required this.height, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surface;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // Strong as far as the clock, then quickly gone.
            stops: const [0, 0.55, 1],
            colors: [
              color.withValues(alpha: 0.92),
              color.withValues(alpha: 0.7),
              color.withValues(alpha: 0),
            ],
          ),
        ),
        child: SizedBox(height: height, width: double.infinity),
      ),
    );
  }
}
