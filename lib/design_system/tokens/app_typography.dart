import 'package:material_ui/material_ui.dart';

/// Uses platform fonts and Material's type scale, preserving system text scaling.
abstract final class AppTypography {
  static TextTheme from(TextTheme base) => base.copyWith(
    headlineLarge: base.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
    titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w600),
  );
}
