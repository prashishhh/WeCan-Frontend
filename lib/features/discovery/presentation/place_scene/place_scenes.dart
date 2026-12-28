import 'package:we_can/features/discovery/presentation/place_scene/scene_brush.dart';
import 'package:we_can/features/discovery/presentation/place_scene/scene_palette.dart';

/// Draws one kind of place.
typedef PlaceScene = void Function(SceneBrush brush);

/// The scene for a category, by its code from the backend's
/// `GET /places/categories`. A new one gets a street.
///
/// The scenes show a kind of place, never a real one, so nobody takes a
/// drawing for the place itself.
PlaceScene placeSceneFor(String category) => switch (category) {
  'attraction' => _attraction,
  'cafe' => _cafe,
  'community-centre' => _communityCentre,
  'coworking' => _coworking,
  'culture' => _culture,
  'fitness' => _fitness,
  'library' => _library,
  'park' => _park,
  'restaurant' => _restaurant,
  'shopping' => _shopping,
  'sports' => _sports,
  'viewpoint' => _viewpoint,
  _ => _street,
};

/// A lit window under an awning.
void _cafe(SceneBrush brush) {
  brush
    ..wall(ScenePalette.cocoa)
    ..box(22, 84, 228, 128, ScenePalette.espresso, radius: 8)
    ..box(28, 90, 216, 116, ScenePalette.glow, radius: 4)
    ..box(28, 164, 216, 42, ScenePalette.amber);
  for (final x in [82.0, 136.0, 190.0]) {
    brush
      ..line(x, 90, x, 122, ScenePalette.espresso)
      ..dome(x - 17, 122, 34, 15, ScenePalette.espresso)
      ..circle(x, 139, 5, ScenePalette.snow);
  }
  for (final x in [92.0, 164.0]) {
    brush
      ..circle(x + 25, 182, 6, ScenePalette.snow)
      ..circle(x + 25, 182, 3, ScenePalette.amber)
      ..bowl(x, 174, 25, 18, ScenePalette.snow, radius: 9);
  }
  brush
    ..box(28, 192, 216, 6, ScenePalette.espresso)
    ..box(0, 0, 272, 34, ScenePalette.espresso)
    ..awning(
      0,
      34,
      272,
      62,
      stripes: 8,
      first: ScenePalette.cream,
      second: ScenePalette.brick,
    )
    ..floor(ScenePalette.espresso, top: 228)
    ..plant(26, 236, ScenePalette.leaf, ScenePalette.coral)
    ..plant(246, 236, ScenePalette.leaf, ScenePalette.coral);
}

/// Trees and a bench in the evening sun.
void _park(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.cream, ScenePalette.mint])
    ..circle(192, 82, 32, ScenePalette.snow)
    ..hills(const [150, 128, 158, 134], ScenePalette.sage)
    ..hills(const [172, 188, 160, 184], ScenePalette.leaf)
    ..tree(48, 214, 118, ScenePalette.pine)
    ..tree(108, 206, 74, ScenePalette.leaf)
    ..tree(236, 216, 104, ScenePalette.pine)
    ..hills(const [222, 206, 214, 200], ScenePalette.pine);
  for (final x in [148.0, 194.0]) {
    brush.line(x, 196, x, 216, ScenePalette.espresso, width: 4);
  }
  brush
    ..box(140, 180, 62, 6, ScenePalette.coral, radius: 2)
    ..box(140, 192, 62, 6, ScenePalette.coral, radius: 2)
    ..hills(const [250, 256, 240, 250], ScenePalette.forest);
}

/// Full shelves.
void _library(SceneBrush brush) {
  brush.wall(ScenePalette.night);
  const colors = [
    ScenePalette.amber,
    ScenePalette.lilac,
    ScenePalette.coral,
    ScenePalette.teal,
    ScenePalette.cream,
    ScenePalette.violet,
    ScenePalette.brick,
  ];
  // Width and height of each book. A zero height leaves a gap.
  const shelves = [
    [
      (18, 58),
      (22, 50),
      (15, 64),
      (26, 46),
      (17, 60),
      (20, 54),
      (14, 0),
      (23, 62),
      (18, 48),
      (25, 56),
      (16, 64),
      (21, 52),
      (19, 60),
      (24, 50),
    ],
    [
      (24, 48),
      (16, 60),
      (20, 54),
      (58, 0),
      (18, 62),
      (25, 50),
      (15, 58),
      (22, 64),
      (19, 46),
      (26, 58),
      (17, 52),
      (21, 62),
      (16, 56),
    ],
    [
      (17, 60),
      (23, 52),
      (19, 64),
      (26, 48),
      (15, 58),
      (21, 62),
      (24, 50),
      (18, 56),
      (54, 0),
      (20, 64),
      (16, 54),
      (25, 60),
    ],
  ];
  for (final (row, books) in shelves.indexed) {
    final base = 78.0 + row * 78;
    var x = -6.0;
    for (final (index, (width, height)) in books.indexed) {
      if (height > 0) {
        final color = colors[(index * 3 + row * 2) % colors.length];
        brush
          ..box(
            x,
            base - height,
            width - 2,
            height.toDouble(),
            color,
            radius: 2,
          )
          ..box(x, base - height + 9, width - 2, 3, ScenePalette.snow);
      }
      x += width;
    }
    brush.box(0, base, 272, 8, ScenePalette.espresso);
  }
  brush
    ..plant(82, 156, ScenePalette.leaf, ScenePalette.cream)
    ..circle(181, 222, 12, ScenePalette.steel)
    ..floor(ScenePalette.night, top: 242);
}

/// Snow peaks behind blue hills, with a string of flags.
void _viewpoint(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.dusk, ScenePalette.peach, ScenePalette.cream])
    ..circle(84, 112, 24, ScenePalette.snow)
    ..shape(const [
      (0, 340),
      (0, 172),
      (40, 146),
      (78, 162),
      (152, 76),
      (196, 122),
      (224, 104),
      (272, 154),
      (272, 340),
    ], ScenePalette.haze)
    ..shape(const [
      (152, 76),
      (196, 122),
      (180, 118),
      (168, 130),
      (154, 114),
      (140, 128),
      (124, 108),
    ], ScenePalette.snow)
    ..shape(const [
      (224, 104),
      (248, 130),
      (234, 126),
      (224, 136),
      (212, 113),
    ], ScenePalette.snow)
    ..hills(const [182, 166, 194, 176], ScenePalette.steel)
    ..hills(const [206, 218, 194, 212], ScenePalette.ocean)
    ..hills(const [252, 232, 246, 226], ScenePalette.deepSea);
  const flags = [
    ScenePalette.steel,
    ScenePalette.snow,
    ScenePalette.brick,
    ScenePalette.leaf,
    ScenePalette.amber,
  ];
  // The string hangs in a shallow curve between the upper corners.
  double height(double x) =>
      30 + 26 * (1 - ((x - 136) / 136) * ((x - 136) / 136));
  for (var x = 0.0; x < 272; x += 16) {
    brush.line(
      x,
      height(x),
      x + 16,
      height(x + 16),
      ScenePalette.snow,
      width: 1,
    );
  }
  for (var i = 0; i < 12; i++) {
    final x = 8.0 + i * 22;
    final top = height(x + 7);
    brush.box(x, top, 15, 18, flags[i % flags.length], radius: 1);
  }
}

/// A table for two under a warm lamp.
void _restaurant(SceneBrush brush) {
  brush
    ..wall(ScenePalette.wine)
    ..shape(const [
      (108, 78),
      (164, 78),
      (232, 204),
      (40, 204),
    ], ScenePalette.brick)
    ..lamp(136, 40, ScenePalette.amber, width: 84);
  // Steam, a bowl and two cups.
  for (final x in [122.0, 136.0, 150.0]) {
    brush.line(x, 134, x, 148, ScenePalette.peach, width: 3);
  }
  brush
    ..bowl(100, 158, 72, 36, ScenePalette.cream, radius: 32)
    ..box(96, 154, 80, 7, ScenePalette.snow, radius: 3)
    ..box(120, 194, 32, 6, ScenePalette.cream);
  for (final x in [56.0, 190.0]) {
    brush
      ..circle(x + 25, 187, 6, ScenePalette.peach)
      ..circle(x + 25, 187, 3, ScenePalette.brick)
      ..bowl(x, 179, 25, 18, ScenePalette.peach, radius: 9)
      ..box(x - 4, 197, 33, 3, ScenePalette.snow, radius: 1);
  }
  brush
    ..box(14, 200, 244, 9, ScenePalette.amber, radius: 4)
    ..box(40, 209, 10, 131, ScenePalette.espresso)
    ..box(222, 209, 10, 131, ScenePalette.espresso)
    ..floor(ScenePalette.espresso, top: 248);
}

/// Two market stalls with full crates.
void _shopping(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.peach, ScenePalette.cream])
    ..box(0, 72, 62, 200, ScenePalette.coral)
    ..box(62, 48, 84, 220, ScenePalette.cocoa)
    ..box(146, 80, 126, 200, ScenePalette.brick);
  for (final x in [76.0, 110.0]) {
    brush.box(x, 62, 20, 26, ScenePalette.glow, radius: 2);
  }
  for (final (x, first, second, fruit) in [
    (8.0, ScenePalette.cream, ScenePalette.teal, ScenePalette.coral),
    (142.0, ScenePalette.cream, ScenePalette.amber, ScenePalette.leaf),
  ]) {
    brush
      ..box(x + 6, 116, 5, 120, ScenePalette.espresso)
      ..box(x + 111, 116, 5, 120, ScenePalette.espresso)
      ..box(x + 11, 130, 100, 60, ScenePalette.espresso);
    for (var i = 0; i < 5; i++) {
      brush
        ..circle(x + 21 + i * 20, 180, 11, fruit)
        ..circle(x + 21 + i * 20, 206, 10, ScenePalette.amber);
    }
    brush
      ..box(x + 6, 184, 110, 16, ScenePalette.cocoa, radius: 2)
      ..box(x + 6, 210, 110, 26, ScenePalette.cocoa, radius: 2)
      ..awning(x, 100, 122, 40, stripes: 6, first: first, second: second);
  }
  brush.floor(ScenePalette.espresso);
}

/// A football field under floodlights.
void _sports(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.dusk, ScenePalette.haze])
    ..hills(const [140, 122, 146, 128], ScenePalette.ocean);
  for (final x in [30.0, 242.0]) {
    brush
      ..line(x, 56, x, 170, ScenePalette.deepSea, width: 5)
      ..box(x - 22, 40, 44, 22, ScenePalette.deepSea, radius: 3);
    for (final light in [-13.0, 0.0, 13.0]) {
      brush.circle(x + light, 51, 5, ScenePalette.glow);
    }
  }
  brush
    ..floor(ScenePalette.leaf, top: 166)
    ..floor(ScenePalette.pine, top: 184)
    ..floor(ScenePalette.leaf, top: 208);
  // The net, then the posts in front of it.
  for (var x = 86.0; x <= 186; x += 12.5) {
    brush.line(x, 116, x, 184, ScenePalette.mist, width: 1);
  }
  for (var y = 126.0; y < 184; y += 12) {
    brush.line(86, y, 186, y, ScenePalette.mist, width: 1);
  }
  brush
    ..line(84, 114, 84, 186, ScenePalette.snow, width: 5)
    ..line(188, 114, 188, 186, ScenePalette.snow, width: 5)
    ..line(84, 114, 188, 114, ScenePalette.snow, width: 5)
    ..line(0, 187, 272, 187, ScenePalette.snow)
    ..circle(160, 216, 15, ScenePalette.snow)
    ..shape(const [
      (160, 209),
      (167, 214),
      (164, 222),
      (156, 222),
      (153, 214),
    ], ScenePalette.deepSea)
    ..floor(ScenePalette.forest, top: 242);
}

/// A barbell on its rack in front of a mirror.
void _fitness(SceneBrush brush) {
  brush
    ..wall(ScenePalette.ocean)
    ..box(24, 34, 224, 118, ScenePalette.steel, radius: 6)
    ..shape(const [
      (70, 34),
      (112, 34),
      (56, 152),
      (24, 152),
      (24, 128),
    ], ScenePalette.haze)
    ..lamp(60, 14, ScenePalette.amber, width: 40)
    ..lamp(212, 14, ScenePalette.amber, width: 40);
  for (final x in [84.0, 180.0]) {
    brush
      ..box(x, 96, 9, 140, ScenePalette.deepSea, radius: 2)
      ..box(x - 14, 228, 37, 8, ScenePalette.deepSea, radius: 2);
  }
  brush.line(18, 128, 254, 128, ScenePalette.mist, width: 6);
  for (final (x, width, height, color) in [
    (34.0, 13.0, 84.0, ScenePalette.coral),
    (49.0, 11.0, 64.0, ScenePalette.amber),
    (225.0, 13.0, 84.0, ScenePalette.coral),
    (212.0, 11.0, 64.0, ScenePalette.amber),
  ]) {
    brush.box(x, 128 - height / 2, width, height, color, radius: 4);
  }
  // Two dumbbells on the floor.
  for (final x in [28.0, 196.0]) {
    brush
      ..box(x + 10, 217, 28, 6, ScenePalette.mist)
      ..box(x, 207, 13, 26, ScenePalette.deepSea, radius: 4)
      ..box(x + 35, 207, 13, 26, ScenePalette.deepSea, radius: 4);
  }
  brush.floor(ScenePalette.deepSea, top: 234);
}

/// Three pictures in a gallery.
void _culture(SceneBrush brush) {
  brush.wall(ScenePalette.cream);
  for (final x in [56.0, 136.0, 216.0]) {
    brush
      ..shape([
        (x - 10, 14),
        (x + 10, 14),
        (x + 38, 172),
        (x - 38, 172),
      ], ScenePalette.snow)
      ..dome(x - 10, 6, 20, 10, ScenePalette.espresso);
  }
  brush
    // Sun over water.
    ..box(22, 62, 68, 88, ScenePalette.espresso)
    ..box(27, 67, 58, 78, ScenePalette.amber)
    ..circle(56, 96, 14, ScenePalette.brick)
    ..box(27, 112, 58, 33, ScenePalette.teal)
    // Plain shapes.
    ..box(104, 46, 64, 112, ScenePalette.espresso)
    ..box(109, 51, 54, 102, ScenePalette.violet)
    ..circle(136, 84, 18, ScenePalette.coral)
    ..shape(const [(109, 153), (136, 100), (163, 153)], ScenePalette.glow)
    // A hill at night.
    ..box(182, 62, 68, 88, ScenePalette.espresso)
    ..box(187, 67, 58, 78, ScenePalette.dusk)
    ..circle(228, 86, 8, ScenePalette.snow)
    ..shape(const [
      (187, 145),
      (212, 104),
      (232, 128),
      (245, 116),
      (245, 145),
    ], ScenePalette.pine)
    ..box(0, 206, 272, 6, ScenePalette.peach)
    ..floor(ScenePalette.cocoa, top: 212)
    ..box(82, 212, 108, 11, ScenePalette.wine, radius: 3)
    ..box(92, 223, 8, 20, ScenePalette.espresso)
    ..box(172, 223, 8, 20, ScenePalette.espresso)
    ..floor(ScenePalette.espresso, top: 243);
}

/// A white tower over the old town.
void _attraction(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.teal, ScenePalette.cream])
    ..circle(62, 74, 22, ScenePalette.snow)
    ..hills(const [150, 134, 160, 140], ScenePalette.haze)
    ..hills(const [170, 182, 162, 176], ScenePalette.steel)
    ..shape(const [
      (140, 236),
      (148, 64),
      (180, 64),
      (188, 236),
    ], ScenePalette.snow)
    ..shape(const [
      (164, 236),
      (164, 64),
      (180, 64),
      (188, 236),
    ], ScenePalette.mist)
    ..box(140, 100, 48, 6, ScenePalette.haze, radius: 2)
    ..box(141, 60, 46, 7, ScenePalette.haze, radius: 2)
    ..box(152, 42, 24, 18, ScenePalette.snow)
    ..dome(149, 28, 30, 15, ScenePalette.amber)
    ..line(164, 12, 164, 30, ScenePalette.amber, width: 3);
  for (final y in [76.0, 118.0, 154.0]) {
    brush.dome(159, y, 10, 18, ScenePalette.ocean);
  }
  for (final (x, y, width, color) in [
    (-6.0, 196.0, 62.0, ScenePalette.coral),
    (50.0, 180.0, 56.0, ScenePalette.cocoa),
    (102.0, 202.0, 46.0, ScenePalette.brick),
    (182.0, 200.0, 50.0, ScenePalette.cocoa),
    (228.0, 184.0, 52.0, ScenePalette.coral),
  ]) {
    brush
      ..box(x, y, width, 80, color)
      ..shape([
        (x - 6, y),
        (x + width / 2, y - 18),
        (x + width + 6, y),
      ], ScenePalette.espresso)
      ..box(x + 12, y + 12, 10, 13, ScenePalette.glow, radius: 1)
      ..box(x + width - 22, y + 12, 10, 13, ScenePalette.glow, radius: 1);
  }
  brush.floor(ScenePalette.espresso);
}

/// A hall with its doors open and bunting over the yard.
void _communityCentre(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.mist, ScenePalette.cream])
    ..hills(const [150, 136, 152, 130], ScenePalette.sage)
    ..tree(24, 220, 100, ScenePalette.pine)
    ..tree(250, 220, 116, ScenePalette.pine)
    ..box(52, 130, 168, 108, ScenePalette.cream)
    ..shape(const [(38, 132), (136, 72), (234, 132)], ScenePalette.brick)
    ..circle(136, 111, 12, ScenePalette.glow)
    ..dome(110, 162, 52, 76, ScenePalette.cocoa)
    ..dome(116, 168, 40, 70, ScenePalette.glow)
    ..box(135, 168, 2, 70, ScenePalette.cocoa);
  for (final x in [66.0, 176.0]) {
    brush
      ..box(x, 154, 30, 38, ScenePalette.steel, radius: 3)
      ..box(x + 14, 154, 2, 38, ScenePalette.cream)
      ..box(x, 172, 30, 2, ScenePalette.cream);
  }
  const flags = [ScenePalette.coral, ScenePalette.teal, ScenePalette.amber];
  double height(double x) =>
      26 + 20 * (1 - ((x - 136) / 136) * ((x - 136) / 136));
  for (var i = 0; i < 12; i++) {
    final x = 4.0 + i * 22;
    brush
      ..line(x, height(x), x + 22, height(x + 22), ScenePalette.cocoa, width: 1)
      ..shape([
        (x + 3, height(x + 3)),
        (x + 19, height(x + 19)),
        (x + 11, height(x + 11) + 17),
      ], flags[i % flags.length]);
  }
  brush
    ..floor(ScenePalette.leaf, top: 226)
    ..floor(ScenePalette.forest, top: 240);
}

/// A desk with a laptop at a window over the city.
void _coworking(SceneBrush brush) {
  brush
    ..wall(ScenePalette.deepSea)
    ..box(24, 28, 224, 146, ScenePalette.espresso, radius: 6)
    ..box(30, 34, 212, 134, ScenePalette.peach);
  for (final (x, y, width, color) in [
    (30.0, 104.0, 36.0, ScenePalette.coral),
    (62.0, 78.0, 34.0, ScenePalette.steel),
    (96.0, 112.0, 40.0, ScenePalette.lilac),
    (132.0, 90.0, 32.0, ScenePalette.coral),
    (164.0, 70.0, 38.0, ScenePalette.steel),
    (200.0, 100.0, 42.0, ScenePalette.lilac),
  ]) {
    brush.box(x, y, width, 168 - y, color);
    for (var row = y + 10; row < 158; row += 16) {
      brush
        ..box(x + 7, row, 7, 8, ScenePalette.glow)
        ..box(x + width - 14, row, 7, 8, ScenePalette.glow);
    }
  }
  brush
    ..box(133, 34, 5, 134, ScenePalette.espresso)
    // The laptop, a mug and a plant.
    ..box(88, 142, 96, 62, ScenePalette.mist, radius: 6)
    ..box(94, 148, 84, 50, ScenePalette.dusk, radius: 2)
    ..box(102, 158, 42, 5, ScenePalette.amber, radius: 2)
    ..box(102, 169, 62, 5, ScenePalette.haze, radius: 2)
    ..box(102, 180, 52, 5, ScenePalette.haze, radius: 2)
    ..box(76, 202, 120, 7, ScenePalette.snow, radius: 3)
    ..circle(230, 197, 7, ScenePalette.coral)
    ..circle(230, 197, 3, ScenePalette.deepSea)
    ..bowl(206, 186, 22, 23, ScenePalette.coral, radius: 5)
    ..plant(44, 209, ScenePalette.leaf, ScenePalette.cream)
    ..box(0, 209, 272, 10, ScenePalette.amber)
    ..floor(ScenePalette.cocoa, top: 219)
    ..floor(ScenePalette.espresso, top: 242);
}

/// Houses at dusk, for a category the app does not know yet.
void _street(SceneBrush brush) {
  brush
    ..sky(const [ScenePalette.night, ScenePalette.dusk, ScenePalette.peach])
    ..circle(206, 62, 18, ScenePalette.snow)
    ..hills(const [166, 146, 172, 150], ScenePalette.violet);
  for (final (x, y, width, color) in [
    (-4.0, 142.0, 66.0, ScenePalette.steel),
    (62.0, 112.0, 58.0, ScenePalette.coral),
    (120.0, 156.0, 62.0, ScenePalette.teal),
    (182.0, 124.0, 54.0, ScenePalette.wine),
    (236.0, 150.0, 50.0, ScenePalette.steel),
  ]) {
    brush
      ..box(x, y, width, 130, color)
      ..box(x - 3, y - 6, width + 6, 8, ScenePalette.espresso);
    for (var row = y + 16; row < 210; row += 30) {
      brush
        ..box(x + 11, row, 13, 17, ScenePalette.glow, radius: 2)
        ..box(x + width - 24, row, 13, 17, ScenePalette.glow, radius: 2);
    }
  }
  brush.floor(ScenePalette.night);
}
