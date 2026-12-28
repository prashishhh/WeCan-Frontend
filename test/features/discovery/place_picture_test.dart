import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_scenes.dart';

void main() {
  // The backend's `GET /places/categories`.
  const categories = [
    'attraction',
    'cafe',
    'community-centre',
    'coworking',
    'culture',
    'fitness',
    'library',
    'park',
    'restaurant',
    'shopping',
    'sports',
    'viewpoint',
  ];

  test('every category has its own drawing, and a new one the street', () {
    final scenes = {
      for (final code in [...categories, 'new-category']) placeSceneFor(code),
    };
    expect(scenes, hasLength(categories.length + 1));
    expect(placeSceneFor('new-category'), same(placeSceneFor('another-one')));
  });

  testWidgets('every drawing paints, wide or tall, and stays silent', (
    tester,
  ) async {
    for (final code in [...categories, 'new-category']) {
      for (final size in const [Size(320, 200), Size(120, 400)]) {
        await tester.pumpWidget(
          Center(
            child: SizedBox.fromSize(
              size: size,
              child: PlacePicture(
                category: Choice(code: code, name: code),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: code);
        expect(tester.getSize(find.byType(PlacePicture)), size);
      }
    }
    expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
  });
}
