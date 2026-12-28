import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';

/// The time left as a number inside its ring, for beside a name on the navy
/// panel. "50 min", or "1:20 hr" from an hour on.
class TimeLeftRing extends StatelessWidget {
  const TimeLeftRing({
    required this.left,
    required this.fraction,
    required this.label,
    super.key,
  });

  final Duration left;

  /// 0 is over, 1 is two hours.
  final double fraction;

  /// The same in words, for screen readers.
  final String label;

  static const _size = 76.0;
  static const _stroke = 6.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final (hours, minutes) = nowClock(left);
    final number = switch ((hours, minutes)) {
      (0, _) => '$minutes',
      (_, 0) => '$hours',
      _ => '$hours:${'$minutes'.padLeft(2, '0')}',
    };
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: TimeRing(
        fraction: fraction,
        size: _size,
        stroke: _stroke,
        color: colors.onFeature,
        track: colors.featureTrack,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.extraSmall),
            child: Column(
              children: [
                Text(
                  number,
                  style: AppTypography.title2
                      .withWeight(FontWeight.w700)
                      .style(colors.onFeature)
                      .copyWith(height: 1),
                ),
                Text(
                  hours == 0 ? strings.nowMinutesUnit : strings.nowHoursUnit,
                  style: AppTypography.caption1.style(
                    colors.onFeatureSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
