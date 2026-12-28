import 'package:material_ui/material_ui.dart';

/// The colours of the drawn places. All scenes share this one set, so they
/// belong together, and it is the same in light and dark mode, like a photo.
///
/// They are part of the drawings, not of the interface, and are therefore
/// kept apart from the design system's colours.
abstract final class ScenePalette {
  static const snow = Color(0xFFFBF3E7);
  static const cream = Color(0xFFF3E3CB);
  static const glow = Color(0xFFFFDF9E);
  static const amber = Color(0xFFF0B566);
  static const peach = Color(0xFFF0B79A);
  static const coral = Color(0xFFD9795D);
  static const brick = Color(0xFFB4513B);
  static const wine = Color(0xFF7A2F38);
  static const cocoa = Color(0xFF6B4230);
  static const espresso = Color(0xFF3B241A);

  static const mint = Color(0xFFB9D3B0);
  static const sage = Color(0xFF8FB79A);
  static const leaf = Color(0xFF4F8A6E);
  static const pine = Color(0xFF2B664F);
  static const forest = Color(0xFF163D2D);

  static const mist = Color(0xFFC3D0DF);
  static const haze = Color(0xFF9DB0C9);
  static const steel = Color(0xFF4F7391);
  static const teal = Color(0xFF3E838C);
  static const ocean = Color(0xFF285571);
  static const deepSea = Color(0xFF103449);

  static const lilac = Color(0xFF8B7BCB);
  static const violet = Color(0xFF55429A);
  static const dusk = Color(0xFF2B4C7E);
  static const night = Color(0xFF241B45);
}
