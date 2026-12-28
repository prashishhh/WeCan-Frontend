/// Corner radii by kind of component, from the design brief's radius tiers.
abstract final class AppRadius {
  /// Tags and small chips.
  static const small = 8.0;

  /// Text fields and compact controls.
  static const medium = 12.0;

  /// Cards and panels.
  static const large = 18.0;

  /// Cards that scroll sideways, and pictures in them.
  static const card = 22.0;

  /// Sheets and large featured containers.
  static const extraLarge = 28.0;

  /// Capsule buttons. Use with a StadiumBorder.
  static const pill = 999.0;
}
