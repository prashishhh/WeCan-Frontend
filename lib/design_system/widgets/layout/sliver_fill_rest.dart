import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Empty room from the end of a short page to the lower edge of the screen,
/// so that the sheet under it reaches that far. Takes no room on a long
/// page. Unlike `SliverFillRemaining` it can end a group of slivers.
class SliverFillRest extends LeafRenderObjectWidget {
  const SliverFillRest({super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverFillRest();
}

class _RenderSliverFillRest extends RenderSliver {
  @override
  void performLayout() {
    final extent = math.max(
      0,
      constraints.viewportMainAxisExtent - constraints.precedingScrollExtent,
    );
    final visible = math.max(
      0,
      math.min(
        extent - constraints.scrollOffset,
        constraints.remainingPaintExtent,
      ),
    );
    geometry = SliverGeometry(
      scrollExtent: extent.toDouble(),
      paintExtent: visible.toDouble(),
      maxPaintExtent: extent.toDouble(),
      hasVisualOverflow: false,
    );
  }
}
