import 'package:material_ui/material_ui.dart';

/// Colour values. Screens use [ColorScheme] roles and [AppStatusColors], never
/// these constants directly, so light and dark mode stay correct.
///
/// Brand colours come from the logo vector (design/logo). Neutrals follow the
/// Apple-style greys in the design brief. Dark-mode brand blue and the status
/// colours are provisional until the design sets them.
abstract final class AppColors {
  // Brand, from the logo.
  static const navy = Color(0xFF062966);
  static const deepNavy = Color(0xFF031B42);
  static const ink = Color(0xFF0E121B);

  /// Navy lightened for dark backgrounds (8:1 on black). Provisional.
  static const navyOnDark = Color(0xFF7DA4E8);
  static const navyTint = Color(0xFFDCE4F5);
  static const navyShade = Color(0xFF1B3A75);

  // Light neutrals.
  static const white = Color(0xFFFFFFFF);
  static const paleGray = Color(0xFFF5F5F7);
  static const offWhite = Color(0xFFFAFAFC);
  static const lightGray = Color(0xFFEDEDF0);
  static const lightGrayStrong = Color(0xFFE8E8ED);
  static const secondaryGray = Color(0xFF6E6E73);
  static const borderSoft = Color(0xFFD2D2D7);
  static const borderStrong = Color(0xFF86868B);

  // Dark neutrals.
  static const black = Color(0xFF000000);
  static const graphiteLow = Color(0xFF161618);
  static const graphite = Color(0xFF1D1D1F);
  static const graphiteHigh = Color(0xFF272729);
  static const graphiteHighest = Color(0xFF2A2A2C);
  static const secondaryGrayOnDark = Color(0xFFA1A1A6);
  static const borderOnDark = Color(0xFF3A3A3C);

  // Cards and featured panels.
  static const cardGray = Color(0xFFF0F2F6);
  static const cardGrayOnDark = Color(0xFF1C1C1E);

  /// [secondaryGray] is too light for small words on the two card fills.
  static const secondaryGrayOnCard = Color(0xFF62656E);
  static const softBlue = Color(0xFFE8EDF6);
  static const softBlueOnDark = Color(0xFF141E33);

  /// Behind the page of one thing. Navy taken down almost to black, so the
  /// colours of its picture stay true.
  static const midnight = Color(0xFF0A1429);

  /// Behind white words on a photo, faded in from the top.
  static const photoShade = Color(0xFF0A0C12);

  /// The count on a button, the same in light and dark mode.
  static const badgeRed = Color(0xFFC4241B);

  // Sign in with Apple and Google. Their brand rules fix these colours, the
  // same in light and dark mode.
  static const providerBorder = Color(0xFF747775);
  static const providerInk = Color(0xFF1F1F1F);

  // Status. Provisional.
  static const errorRed = Color(0xFFD70015);
  static const errorRedOnDark = Color(0xFFFF6961);
  static const successGreen = Color(0xFF1F7A35);
  static const successGreenOnDark = Color(0xFF30D158);
}
