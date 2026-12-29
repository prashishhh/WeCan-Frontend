import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/day_row.dart';
import 'package:we_can/design_system/widgets/inputs/time_sheet.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// The second question of a plan: its day, and from when until when.
/// Moving the start keeps the length.
class WhenStep extends StatelessWidget {
  const WhenStep({
    required this.form,
    required this.now,
    required this.needsCheck,
    required this.text,
    required this.onChanged,
    super.key,
  });

  final PlanForm form;
  final DateTime now;

  /// Whether staff look at it first, which takes up to a day.
  final bool needsCheck;
  final DiscoveryText text;
  final ValueChanged<PlanForm> onChanged;

  static const _checkTakes = Duration(hours: 24);

  void _start(DateTime startsAt) {
    final length = form.endsAt.difference(form.startsAt);
    onChanged(form.copyWith(startsAt: startsAt, endsAt: startsAt.add(length)));
  }

  /// Keeps the time and takes the day that is [index] days from today.
  void _day(int index) {
    final day = text.today.add(Duration(days: index));
    final time = NepalTime.of(form.startsAt);
    _start(NepalTime.at(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> _startTime(BuildContext context) async {
    final day = NepalTime.of(form.startsAt);
    final time = await showTimeSheet(
      context,
      title: text.strings.makePlanFrom,
      doneLabel: text.strings.makePlanDone,
      initial: day,
    );
    if (time == null) return;
    _start(NepalTime.at(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> _endTime(BuildContext context) async {
    final first = NepalTime.dayOf(form.startsAt);
    final time = await showTimeSheet(
      context,
      title: text.strings.makePlanUntil,
      doneLabel: text.strings.makePlanDone,
      initial: NepalTime.of(form.endsAt),
      firstDay: first,
      lastDay: first.add(Duration(days: form.limits.daysLong)),
    );
    if (time == null) return;
    onChanged(
      form.copyWith(
        endsAt: NepalTime.at(
          time.year,
          time.month,
          time.day,
          time.hour,
          time.minute,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final problem = form.timeProblem(now);
    final startDay = NepalTime.dayOf(form.startsAt);
    final length = planLength(form.endsAt.difference(form.startsAt), strings);
    final isSoon = needsCheck && form.startsAt.difference(now) < _checkTakes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayRow(
          count: form.limits.daysAhead + 1,
          chosen: startDay.difference(text.today).inDays,
          dayOf: (index) {
            // Noon, so that the day is the same whatever the offset.
            final day = NepalTime.at(
              text.today.year,
              text.today.month,
              text.today.day + index,
              12,
            );
            return (
              weekday: text.shortWeekday(day),
              number: text.dayNumber(day),
              name: '${text.dayName(day)}, ${text.date(day)}',
            );
          },
          onTap: _day,
        ),
        const SizedBox(height: AppSpacing.extraLarge),
        _TimeButton(
          title: strings.makePlanFrom,
          time: text.time(form.startsAt),
          detail: '${text.dayName(form.startsAt)}, ${text.date(form.startsAt)}',
          onTap: () => _startTime(context),
        ),
        const SizedBox(height: AppSpacing.large),
        _TimeButton(
          title: strings.makePlanUntil,
          time: text.time(form.endsAt),
          detail: length.isEmpty
              ? text.date(form.endsAt)
              : startDay == NepalTime.dayOf(form.endsAt)
              ? strings.makePlanSameDay(length)
              : strings.makePlanOtherDay(
                  '${text.dayName(form.endsAt)}, ${text.date(form.endsAt)}',
                  length,
                ),
          onTap: () => _endTime(context),
        ),
        const SizedBox(height: AppSpacing.large),
        QuestionInset(
          child: Text(
            strings.makePlanTimeHelp(
              form.limits.daysAhead,
              form.limits.daysLong,
            ),
            style: AppTypography.footnote.style(
              AppPanelColors.of(context).onFeatureSecondary,
            ),
          ),
        ),
        // The closing time of registration is asked for later.
        if (problem != null && problem != PlanTimeProblem.registrationEnds)
          PlanNotice(strings.makePlanTimeProblem(problem.name))
        else if (isSoon)
          PlanNotice(strings.makePlanSoon),
      ],
    );
  }
}

/// A large time that can be changed.
class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.title,
    required this.time,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String time;
  final String detail;
  final VoidCallback onTap;

  static const _maxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return QuestionInset(
      child: Pressable(
        onTap: onTap,
        radius: AppRadius.medium,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.subheadline.style(colors.onFeatureSecondary),
            ),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxScale,
              child: Text(
                time,
                style: AppTypography.dial.style(colors.onFeature),
              ),
            ),
            Text(detail, style: AppTypography.headline.style(colors.onFeature)),
          ],
        ),
      ),
    );
  }
}
