import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';

/// Two ages in the largest letters, and a slider to change them.
class AgeChoice extends StatelessWidget {
  const AgeChoice({required this.ages, required this.onChanged, super.key});

  final AgeRange ages;
  final ValueChanged<AgeRange> onChanged;

  static const _track = 6.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final colors = AppPanelColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                strings.meetAgeRange(ages.from, ages.to),
                textScaler: TextScaler.noScaling,
                style: AppTypography.day.style(primary),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: _track,
            activeTrackColor: primary,
            inactiveTrackColor: colors.card,
            thumbColor: primary,
            overlayColor: colors.tint,
            // Only the range matters, not each year on the way.
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: RangeSlider(
            min: allAges.from.toDouble(),
            max: allAges.to.toDouble(),
            divisions: allAges.to - allAges.from,
            values: RangeValues(ages.from.toDouble(), ages.to.toDouble()),
            labels: RangeLabels('${ages.from}', '${ages.to}'),
            semanticFormatterCallback: (value) => '${value.round()}',
            onChanged: (values) {
              final next = (from: values.start.round(), to: values.end.round());
              if (next == ages) return;
              AppHaptics.selection();
              onChanged(next);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        PageInset(
          child: Text(
            strings.meetAgeHint,
            style: AppTypography.callout.style(colors.secondary),
          ),
        ),
      ],
    );
  }
}
