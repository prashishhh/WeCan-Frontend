import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';

/// The wordmark's colours for one brightness. The eyes are painted in the
/// page colour so they read as holes in the letters.
final class WordmarkPalette {
  const WordmarkPalette(this.we, this.can, this.eyes);

  static WordmarkPalette of(Brightness brightness) =>
      brightness == Brightness.dark
      ? const WordmarkPalette(
          AppColors.paleGray,
          AppColors.navyOnDark,
          AppColors.graphite,
        )
      : const WordmarkPalette(AppColors.ink, AppColors.navy, AppColors.white);

  final Color we;
  final Color can;
  final Color eyes;
}

/// The outlines of the letters, in the coordinate system of
/// design/logo/WeCan-Wordmark.svg. Shared by everything that draws them.
abstract final class WordmarkLetters {
  static final w = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(6.3, 45.8)
    ..cubicTo(6.3, 26.7, 17.1, 15.2, 34.1, 15.2)
    ..cubicTo(47.2, 15.2, 53.1, 21.9, 53.1, 34.9)
    ..cubicTo(53.1, 42, 49.4, 58, 57.2, 58)
    ..cubicTo(61.7, 58, 63, 50.9, 64.2, 41.2)
    ..cubicTo(65.2, 32.9, 70.2, 27.1, 78.4, 27.1)
    ..cubicTo(86.7, 27.1, 90.6, 34.3, 92.5, 44.4)
    ..cubicTo(94, 52.5, 96.8, 58.2, 100.1, 58.2)
    ..cubicTo(104, 58.2, 105.2, 53.9, 105.2, 48.8)
    ..cubicTo(105.2, 43.6, 103.1, 38.4, 103.1, 32.4)
    ..cubicTo(103.1, 19.8, 111.3, 11.8, 124.3, 11.8)
    ..cubicTo(137.3, 11.8, 146, 20.2, 146, 34.8)
    ..cubicTo(146, 82.6, 117.8, 116.2, 74.7, 116.2)
    ..cubicTo(43.3, 116.2, 22.5, 99.5, 13.4, 74.6)
    ..cubicTo(8.7, 61.7, 6.3, 52.9, 6.3, 45.8)
    ..close();

  static final e = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(185.2, 14.9)
    ..cubicTo(201.1, 14.9, 215.3, 24.9, 215.3, 40.3)
    ..cubicTo(215.3, 56.7, 201.8, 69.4, 176.2, 67.7)
    ..cubicTo(176.9, 73.9, 183.2, 76.7, 190.1, 76.7)
    ..cubicTo(197.3, 76.7, 201.5, 73.5, 204.4, 69)
    ..cubicTo(206.1, 66.4, 208.1, 65.4, 211.1, 65.4)
    ..cubicTo(217.6, 65.4, 220.1, 70, 220.1, 76.3)
    ..cubicTo(220.1, 96.1, 205.2, 108.3, 185.7, 108.3)
    ..cubicTo(161.8, 108.3, 145.5, 94.1, 145.5, 72.2)
    ..cubicTo(145.5, 65.5, 147.5, 55.2, 149.1, 46.9)
    ..cubicTo(152.6, 28.5, 166.4, 14.9, 185.2, 14.9)
    ..close()
    ..moveTo(171.9, 48.6)
    ..cubicTo(171.9, 43.3, 178.6, 35.3, 185.5, 35.3)
    ..cubicTo(189.6, 35.3, 192.1, 37.9, 192.1, 42.1)
    ..cubicTo(192.1, 48.2, 184.7, 52.5, 177.7, 52.5)
    ..cubicTo(173.6, 52.5, 171.9, 51.3, 171.9, 48.6)
    ..close();

  static final c = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(290, 11.7)
    ..cubicTo(303.7, 11.7, 317.1, 17.8, 317.1, 29.8)
    ..cubicTo(317.1, 40.4, 310.4, 47.8, 302.7, 47.8)
    ..cubicTo(296.1, 47.8, 297.5, 40.5, 289.7, 40.5)
    ..cubicTo(282.1, 40.5, 276.4, 47.1, 276.4, 57.7)
    ..cubicTo(276.4, 66.3, 281.8, 70.9, 289.2, 70.9)
    ..cubicTo(299, 70.9, 300.2, 62.6, 306.4, 62.6)
    ..cubicTo(312.4, 62.6, 314.6, 68.2, 314.6, 74.7)
    ..cubicTo(314.6, 93.8, 301.9, 106.8, 281.8, 106.8)
    ..cubicTo(259, 106.8, 243.6, 89, 243.6, 63.2)
    ..cubicTo(243.6, 37.3, 264.4, 11.7, 290, 11.7)
    ..close();

  static final a = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(321.3, 39.2)
    ..cubicTo(321.3, 26.2, 336.4, 12.9, 353.7, 12.9)
    ..cubicTo(378.7, 12.9, 390.2, 29.4, 390.2, 55.4)
    ..cubicTo(390.2, 68.8, 390.6, 75.1, 391.6, 82.5)
    ..cubicTo(393.3, 96.2, 389.2, 104, 379.5, 104)
    ..cubicTo(370.8, 104, 369.9, 95.4, 368, 95.4)
    ..cubicTo(366.6, 95.4, 361.7, 106.8, 343.5, 106.8)
    ..cubicTo(326.2, 106.8, 317.9, 98.5, 317.9, 82.5)
    ..cubicTo(317.9, 61, 330.2, 49.3, 353.8, 45.8)
    ..cubicTo(356.2, 45.4, 357.7, 45, 357.7, 43.2)
    ..cubicTo(357.7, 40.3, 354.6, 38.9, 350.8, 38.9)
    ..cubicTo(342.3, 38.9, 339.7, 48.4, 329.8, 48.4)
    ..cubicTo(324.3, 48.4, 321.3, 45.2, 321.3, 39.2)
    ..close()
    ..moveTo(341.1, 71.5)
    ..cubicTo(341.1, 66.1, 347.1, 59.8, 353.7, 59.8)
    ..cubicTo(358.7, 59.8, 362, 63.1, 362, 68)
    ..cubicTo(362, 74.2, 355.8, 79.9, 350, 79.9)
    ..cubicTo(344, 79.9, 341.1, 77.2, 341.1, 71.5)
    ..close();

  static final n = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(393.8, 55.8)
    ..cubicTo(393.8, 23.6, 412.2, 6.1, 436.5, 6.1)
    ..cubicTo(463.4, 6.1, 483.1, 30, 483.1, 68.6)
    ..cubicTo(483.1, 90.4, 475, 104, 460.9, 104)
    ..cubicTo(449.8, 104, 444.8, 96.7, 444.8, 82.6)
    ..cubicTo(444.8, 69.4, 445.6, 57.7, 437.3, 57.7)
    ..cubicTo(429, 57.7, 429.3, 68.6, 429.3, 82.6)
    ..cubicTo(429.3, 96.2, 423.7, 104, 413.1, 104)
    ..cubicTo(395.8, 104, 394.6, 86.1, 393.8, 55.8)
    ..close();
}
