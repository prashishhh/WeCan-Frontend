import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/presentation/place_scene/scene_palette.dart';

/// The simple shapes that every scene is made of.
///
/// Scenes are drawn on a card of [size]. The words of the card cover what
/// lies below [ground], so nothing important belongs there.
final class SceneBrush {
  const SceneBrush(this._canvas);

  final Canvas _canvas;

  static const size = Size(272, 340);
  static const ground = 236.0;

  static final _all = Offset.zero & size;

  /// Covers everything with [colors], from top to bottom.
  void sky(List<Color> colors) => _canvas.drawRect(
    _all,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        // The lower part lies behind hills and floors.
        end: const Alignment(0, 0.3),
        colors: colors,
      ).createShader(_all),
  );

  void wall(Color color) => _canvas.drawRect(_all, _fill(color));

  /// The dark floor that the words stand on.
  void floor(Color color, {double top = ground}) =>
      box(0, top, size.width, size.height - top, color);

  void box(
    double x,
    double y,
    double width,
    double height,
    Color color, {
    double radius = 0,
  }) => _canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, width, height),
      Radius.circular(radius),
    ),
    _fill(color),
  );

  /// A box with a round lower edge, such as a cup, a pot or a cloth.
  void bowl(
    double x,
    double y,
    double width,
    double height,
    Color color, {
    double? radius,
  }) {
    final corner = Radius.circular(radius ?? height);
    _canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(x, y, width, height),
        bottomLeft: corner,
        bottomRight: corner,
      ),
      _fill(color),
    );
  }

  /// A box with a round upper edge, such as a lamp shade or a door.
  void dome(double x, double y, double width, double height, Color color) {
    final corner = Radius.circular(width / 2);
    _canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(x, y, width, height),
        topLeft: corner,
        topRight: corner,
      ),
      _fill(color),
    );
  }

  void circle(double x, double y, double radius, Color color) =>
      _canvas.drawCircle(Offset(x, y), radius, _fill(color));

  void oval(double x, double y, double width, double height, Color color) =>
      _canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: width, height: height),
        _fill(color),
      );

  void line(
    double fromX,
    double fromY,
    double toX,
    double toY,
    Color color, {
    double width = 2,
  }) => _canvas.drawLine(
    Offset(fromX, fromY),
    Offset(toX, toY),
    Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );

  void shape(List<(double, double)> points, Color color) => _canvas.drawPath(
    Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true),
    _fill(color),
  );

  /// A soft ridge through evenly spaced [heights], filled to the bottom.
  void hills(List<double> heights, Color color) {
    final step = size.width / (heights.length - 1);
    final path = Path()..moveTo(0, heights.first);
    for (var i = 1; i < heights.length; i++) {
      final middle = step * (i - 0.5);
      path.cubicTo(
        middle,
        heights[i - 1],
        middle,
        heights[i],
        step * i,
        heights[i],
      );
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    _canvas.drawPath(path, _fill(color));
  }

  /// A row of round-ended stripes in two colours, as over a shop.
  void awning(
    double x,
    double y,
    double width,
    double height, {
    required int stripes,
    required Color first,
    required Color second,
  }) {
    final stripe = width / stripes;
    for (var i = 0; i < stripes; i++) {
      bowl(
        x + stripe * i,
        y,
        stripe,
        height,
        i.isEven ? first : second,
        radius: stripe / 2,
      );
    }
  }

  void tree(double x, double base, double height, Color color) {
    box(
      x - height * 0.05,
      base - height * 0.5,
      height * 0.1,
      height * 0.5,
      ScenePalette.forest,
      radius: 2,
    );
    oval(x, base - height * 0.62, height * 0.6, height * 0.76, color);
  }

  /// A plant in a pot that stands on [base].
  void plant(double x, double base, Color leaves, Color pot) {
    for (final (lean, height) in [(-14.0, 30.0), (0.0, 42.0), (14.0, 32.0)]) {
      shape([
        (x, base - 14),
        (x + lean - 7, base - 14 - height * 0.6),
        (x + lean, base - 14 - height),
        (x + lean + 7, base - 14 - height * 0.6),
      ], leaves);
    }
    bowl(x - 11, base - 18, 22, 18, pot, radius: 6);
  }

  /// A lamp that hangs from the ceiling.
  void lamp(double x, double length, Color shade, {double width = 36}) {
    line(x, 0, x, length, shade);
    circle(x, length + width * 0.44, width * 0.17, ScenePalette.glow);
    dome(x - width / 2, length, width, width * 0.44, shade);
  }

  static Paint _fill(Color color) => Paint()..color = color;
}
