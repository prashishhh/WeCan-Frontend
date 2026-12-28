import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Apple-style text styles for iPhone and Android.
///
/// Sizes and line heights follow Apple's iPhone text styles. Inter Tight
/// (headings) and Inter (text) stand in for SF Pro, which may only ship on
/// Apple devices; both are bundled, so every phone shows the same fonts.
/// Text lines get slightly more height than SF Pro needs, as Inter is taller.
///
/// Sizes are at the default text size: the phone's text-size setting scales
/// them, so never give text a fixed-height box.
abstract final class AppTypography {
  static const displayFamily = 'Inter Tight';
  static const textFamily = 'Inter';

  /// The one title on a large picture or colour panel. Tight, so a short
  /// title reads as one shape.
  static const display = AppTextStyle(
    displayFamily,
    38,
    41,
    FontWeight.w700,
    tracking: -1,
  );

  /// The large day on the page of a plan without a picture.
  static const day = AppTextStyle(
    displayFamily,
    60,
    62,
    FontWeight.w700,
    tracking: -1.8,
  );

  /// The length of time in the middle of a dial.
  static const dial = AppTextStyle(
    displayFamily,
    46,
    50,
    FontWeight.w700,
    tracking: -1.2,
  );

  /// The same for a panel that shares the row with others.
  static const poster = AppTextStyle(
    displayFamily,
    32,
    35,
    FontWeight.w700,
    tracking: -0.8,
  );
  static const largeTitle = AppTextStyle(
    displayFamily,
    34,
    41,
    FontWeight.w700,
  );
  static const title1 = AppTextStyle(displayFamily, 28, 34, FontWeight.w600);
  static const title2 = AppTextStyle(displayFamily, 22, 28, FontWeight.w600);
  static const title3 = AppTextStyle(displayFamily, 20, 25, FontWeight.w600);
  static const headline = AppTextStyle(textFamily, 17, 22, FontWeight.w600);
  static const body = AppTextStyle(textFamily, 17, 24, FontWeight.w400);
  static const callout = AppTextStyle(textFamily, 16, 22, FontWeight.w400);
  static const subheadline = AppTextStyle(textFamily, 15, 21, FontWeight.w400);
  static const footnote = AppTextStyle(textFamily, 13, 18, FontWeight.w400);
  static const caption1 = AppTextStyle(textFamily, 12, 16, FontWeight.w400);
  static const caption2 = AppTextStyle(textFamily, 11, 14, FontWeight.w400);

  /// Button labels.
  static const button = AppTextStyle(textFamily, 17, 22, FontWeight.w600);

  /// Every style above, by its Apple name where it has one, for the style guide and tests.
  static const all = {
    'Day': day,
    'Dial': dial,
    'Display': display,
    'Poster': poster,
    'Large Title': largeTitle,
    'Title 1': title1,
    'Title 2': title2,
    'Title 3': title3,
    'Headline': headline,
    'Body': body,
    'Callout': callout,
    'Subheadline': subheadline,
    'Footnote': footnote,
    'Caption 1': caption1,
    'Caption 2': caption2,
    'Button': button,
  };

  /// Maps the styles onto Material's roles, so Flutter's own widgets use them.
  static TextTheme textTheme(Color text, Color secondaryText) {
    TextStyle s(AppTextStyle spec, [Color? color]) => spec.style(color ?? text);
    return TextTheme(
      displayLarge: s(largeTitle),
      displayMedium: s(largeTitle),
      displaySmall: s(title1),
      headlineLarge: s(largeTitle),
      headlineMedium: s(title1),
      headlineSmall: s(title2),
      titleLarge: s(title3),
      titleMedium: s(headline),
      titleSmall: s(subheadline.withWeight(FontWeight.w600)),
      bodyLarge: s(body),
      bodyMedium: s(subheadline),
      bodySmall: s(footnote, secondaryText),
      labelLarge: s(button),
      labelMedium: s(footnote.withWeight(FontWeight.w500)),
      labelSmall: s(caption1.withWeight(FontWeight.w500)),
    );
  }
}

/// One text style: family, size and weight at the default text size.
final class AppTextStyle {
  const AppTextStyle(
    this.family,
    this.size,
    this.lineHeight,
    this.weight, {
    this.tracking = 0,
  });

  final String family;
  final double size;
  final double lineHeight;
  final FontWeight weight;

  /// Space between letters, for Inter Tight only. Inter follows its own
  /// rule, see [letterSpacing].
  final double tracking;

  AppTextStyle withWeight(FontWeight value) =>
      AppTextStyle(family, size, lineHeight, value, tracking: tracking);

  /// Inter's recommended tracking for its size. Inter Tight is already
  /// tightened for headings, so it uses [tracking], mostly none.
  double get letterSpacing {
    if (family != AppTypography.textFamily) return tracking;
    final em = -0.0223 + 0.185 * math.exp(-0.1745 * size);
    return double.parse((em * size).toStringAsFixed(2));
  }

  TextStyle style(Color color) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: letterSpacing,
    // The bundled fonts are variable; Flutter maps fontWeight onto their
    // weight axis, so no separate fontVariations are needed.
    fontWeight: weight,
    color: color,
    leadingDistribution: TextLeadingDistribution.even,
  );
}
