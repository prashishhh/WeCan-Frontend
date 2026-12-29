import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Lets the whole app sit closer to the lower edge of an iPhone.
///
/// iPhone reserves 34 points for its home indicator, which fills only the
/// lower 13. Buttons, sheets and the tab bar may come closer, so they sit as
/// low as in other apps. Android's buttons need all of their space.
class LowerEdge extends StatelessWidget {
  const LowerEdge({required this.child, super.key});

  final Widget child;

  static const _share = 0.55;

  /// Keeps clear of the indicator itself, also on an iPad or sideways.
  static const _least = 16.0;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return child;
    final media = MediaQuery.of(context);
    final inset = media.padding.bottom;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          bottom: min(inset, max(inset * _share, _least)),
        ),
      ),
      child: child,
    );
  }
}
