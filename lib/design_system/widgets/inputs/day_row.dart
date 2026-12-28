import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// Days side by side on the navy panel, for choosing one.
class DayRow extends StatefulWidget {
  const DayRow({
    required this.count,
    required this.chosen,
    required this.dayOf,
    required this.onTap,
    super.key,
  });

  final int count;

  /// The place of the chosen one. It may lie outside the row.
  final int chosen;

  /// The short weekday, the number and the whole name of one day. Screen
  /// readers say the last.
  final ({String weekday, String number, String name}) Function(int index)
  dayOf;
  final ValueChanged<int> onTap;

  @override
  State<DayRow> createState() => _DayRowState();
}

class _DayRowState extends State<DayRow> {
  static const _width = 64.0;
  static const _height = 84.0;
  static const _maxScale = 1.3;

  late final _scroll = ScrollController(
    initialScrollOffset:
        (widget.chosen - 1).clamp(0, widget.count) *
        (_width + AppSpacing.small),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _maxScale,
    child: Builder(
      builder: (context) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(_height),
        child: ListView.builder(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          itemExtent: _width + AppSpacing.small,
          itemCount: widget.count,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.extraSmall,
            ),
            child: _day(context, index),
          ),
        ),
      ),
    ),
  );

  Widget _day(BuildContext context, int index) {
    final colors = AppPanelColors.of(context);
    final isChosen = index == widget.chosen;
    final (:weekday, :number, :name) = widget.dayOf(index);
    final word = isChosen ? colors.feature : colors.onFeature;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        widget.onTap(index);
      },
      label: name,
      selected: isChosen,
      radius: AppRadius.large,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        decoration: BoxDecoration(
          color: isChosen ? colors.onFeature : colors.featureTrack,
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(weekday, style: AppTypography.footnote.style(word)),
            Text(
              number,
              style: AppTypography.title2
                  .withWeight(FontWeight.w700)
                  .style(word),
            ),
          ],
        ),
      ),
    );
  }
}
