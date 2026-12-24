import 'package:material_ui/material_ui.dart';

/// Animation speeds and curves. Apple-style motion is quick and eases out:
/// it starts fast and settles gently.
abstract final class AppMotion {
  /// Press feedback and small state changes.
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
}
