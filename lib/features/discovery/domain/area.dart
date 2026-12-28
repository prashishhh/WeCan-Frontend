/// A city or municipality of Nepal. People and plans are placed by area,
/// never by a position.
final class Area {
  const Area({required this.code, required this.name, required this.district});

  final String code;
  final String name;

  /// Tells apart areas that share a name.
  final String district;

  @override
  bool operator ==(Object other) => other is Area && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
