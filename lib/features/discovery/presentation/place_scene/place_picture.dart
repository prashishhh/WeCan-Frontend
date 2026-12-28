import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_scenes.dart';
import 'package:we_can/features/discovery/presentation/place_scene/scene_brush.dart';

/// Stands in for the photo of a place that has none: a small drawing of its
/// category. It fills its box like a photo, from the top.
///
/// Decorative: the words around it name the place and its category.
class PlacePicture extends StatelessWidget {
  const PlacePicture({required this.category, super.key});

  final Choice category;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: RepaintBoundary(
          child: CustomPaint(
            size: SceneBrush.size,
            painter: _ScenePainter(category.code),
          ),
        ),
      ),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.category);

  final String category;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    placeSceneFor(category)(SceneBrush(canvas));
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.category != category;
}
