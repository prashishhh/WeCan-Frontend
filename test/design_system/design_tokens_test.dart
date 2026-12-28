import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('text styles follow the Apple phone scale with bundled fonts', () {
    final sizes = AppTypography.all.values.map((s) => s.size).toList();
    expect(AppTypography.largeTitle.size, 34);
    expect(sizes.reduce(math.min), greaterThanOrEqualTo(11));
    for (final spec in AppTypography.all.values) {
      expect(spec.family, anyOf('Inter', 'Inter Tight'));
      expect(spec.lineHeight, greaterThanOrEqualTo(spec.size));
    }
    expect(AppTypography.body.size, 17);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    test('$name theme text and actions are readable', () {
      final s = theme.colorScheme;
      final status = theme.extension<AppStatusColors>()!;
      final panel = theme.extension<AppPanelColors>()!;
      // WCAG AA: 4.5:1 for text, 3:1 for borders and large text.
      expect(_contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(s.onSurfaceVariant, s.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(s.onSurfaceVariant, s.surfaceContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      for (final fill in [panel.card, panel.tint]) {
        expect(_contrast(s.onSurface, fill), greaterThanOrEqualTo(4.5));
        expect(_contrast(panel.secondary, fill), greaterThanOrEqualTo(4.5));
      }
      expect(_contrast(s.primary, panel.tint), greaterThanOrEqualTo(3));
      expect(
        _contrast(
          Color.alphaBlend(panel.onFeatureSecondary, panel.feature),
          panel.feature,
        ),
        greaterThanOrEqualTo(4.5),
      );
      // Fields and choices on a full page.
      final fill = Color.alphaBlend(panel.featureTrack, panel.midnight);
      for (final behind in [panel.midnight, fill]) {
        expect(
          _contrast(Color.alphaBlend(panel.onFeatureSecondary, behind), behind),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(_contrast(panel.onBadge, panel.badge), greaterThanOrEqualTo(4.5));
      expect(_contrast(s.primary, s.surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(s.error, s.surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(s.onError, s.error), greaterThanOrEqualTo(4.5));
      expect(_contrast(status.success, s.surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(s.outline, s.surface), greaterThanOrEqualTo(3));
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Inter');
      expect(theme.textTheme.headlineLarge?.fontFamily, 'Inter Tight');
    });
  }
}
