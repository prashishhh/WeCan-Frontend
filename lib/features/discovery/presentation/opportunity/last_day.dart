import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/widgets/inputs/day_sheet.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';

/// The end of [day] on a clock in Nepal, when an opportunity closes.
DateTime endOfDay(DateTime day) =>
    NepalTime.at(day.year, day.month, day.day, 23, 59);

/// The last day that can be chosen at [now]. The backend counts from this
/// minute, so the evening of its very last day would already be too late.
DateTime furthestDay(DateTime now) =>
    NepalTime.dayOf(now)
        .add(const Duration(days: OpportunityLimits.daysAhead - 1));

/// Asks for the last day and returns its end. Null when closed without a
/// choice.
Future<DateTime?> chooseLastDay(
  BuildContext context, {
  required DateTime now,
  required DateTime? chosen,
}) async {
  final strings = AppLocalizations.of(context);
  final today = NepalTime.dayOf(now);
  final day = await showDaySheet(
    context,
    title: strings.opportunityLastDay,
    doneLabel: strings.opportunityLastDayDone,
    initial: chosen == null
        ? today.add(const Duration(days: 30))
        : NepalTime.dayOf(chosen),
    firstDay: today,
    lastDay: furthestDay(now),
  );
  return day == null ? null : endOfDay(day);
}
