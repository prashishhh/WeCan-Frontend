/// One entry of a list the backend keeps, such as a category.
final class Choice {
  const Choice({required this.code, required this.name});

  /// Stable; the app picks an icon by it.
  final String code;

  /// The backend's English name, for codes the app does not know yet.
  final String name;
}
