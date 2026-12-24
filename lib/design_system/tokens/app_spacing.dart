/// Spacing on a 4-point grid, mostly in steps of 8.
abstract final class AppSpacing {
  static const extraSmall = 4.0;
  static const small = 8.0;
  static const smallMedium = 12.0;
  static const medium = 16.0;
  static const mediumLarge = 20.0;
  static const large = 24.0;
  static const extraLarge = 32.0;
  static const huge = 48.0;

  /// Side margin for screen content on phones.
  static const screenEdge = 20.0;

  /// Smallest tap target that suits both iPhone (44) and Android (48).
  static const minTapTarget = 48.0;

  static const contentMaxWidth = 560.0;
}
