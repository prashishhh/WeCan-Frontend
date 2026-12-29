import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// The day and the time of a plan in the largest letters of the app. Each
/// stays on one line and gets smaller when it does not fit.
class PlanDay extends StatelessWidget {
  const PlanDay({
    required this.day,
    required this.time,
    required this.dayColor,
    required this.timeColor,
    super.key,
  });

  final String day;
  final String time;
  final Color dayColor;
  final Color timeColor;

  static const _maxScale = 1.1;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(day, style: AppTypography.day.style(dayColor)),
              Text(time, style: AppTypography.day.style(timeColor)),
            ],
          ),
        ),
      ),
    ),
  );
}
