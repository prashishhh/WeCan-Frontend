import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Motion values. Apple-style motion is quick, small and physical: things
/// move a few points, settle with a spring, and never perform for their own
/// sake. See docs/design/DESIGN.md, section 8.
abstract final class AppMotion {
  /// Pressing down, and small state changes.
  static const fast = Duration(milliseconds: 120);

  /// Most transitions: showing, hiding, moving a control.
  static const normal = Duration(milliseconds: 250);

  /// Large changes, such as a sheet or a screen-sized element.
  static const slow = Duration(milliseconds: 400);

  static const standard = Curves.easeOutCubic;
  static const emphasized = Curves.easeInOutCubicEmphasized;

  /// How far a pressed control shrinks, and how much it dims.
  static const pressedScale = 0.97;
  static const pressedOpacity = 0.7;

  /// Release spring: settles in about 0.35 s with a barely visible overshoot,
  /// like UIKit's default spring (response 0.35, damping 0.75).
  static final release = _spring(response: 0.35, dampingRatio: 0.75);

  /// Entrance of a screen's content: each item rises [entranceOffset] points
  /// while fading in, [entranceStagger] after the one before it.
  static const entrance = Duration(milliseconds: 420);
  static const entranceStagger = Duration(milliseconds: 40);
  static const entranceOffset = 12.0;

  /// At most this many items are staggered; later ones enter with the last,
  /// so long screens never make people wait.
  static const entranceMaxStaggered = 6;

  /// True when the phone's "reduce motion" setting is on. Then nothing moves
  /// or scales: changes only fade.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static SpringDescription _spring({
    required double response,
    required double dampingRatio,
  }) {
    const mass = 1.0;
    final stiffness = math.pow(2 * math.pi / response, 2) * mass;
    return SpringDescription.withDampingRatio(
      mass: mass,
      stiffness: stiffness.toDouble(),
      ratio: dampingRatio,
    );
  }
}
