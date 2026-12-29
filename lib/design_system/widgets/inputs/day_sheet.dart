import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// Asks for a day on a calendar, the same on iPhone and Android.
///
/// Every value is a date on a calendar, without a time zone. The result is
/// null when the sheet is closed without a choice.
Future<DateTime?> showDaySheet(
  BuildContext context, {
  required String title,
  required String doneLabel,
  required DateTime initial,
  required DateTime firstDay,
  required DateTime lastDay,
}) => showAppSheet<DateTime>(
  context,
  builder: (context) => _DaySheet(
    title: title,
    doneLabel: doneLabel,
    initial: initial.isBefore(firstDay)
        ? firstDay
        : initial.isAfter(lastDay)
        ? lastDay
        : initial,
    firstDay: firstDay,
    lastDay: lastDay,
  ),
);

class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.title,
    required this.doneLabel,
    required this.initial,
    required this.firstDay,
    required this.lastDay,
  });

  final String title;
  final String doneLabel;
  final DateTime initial;
  final DateTime firstDay;
  final DateTime lastDay;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  /// The days stand in seven columns, which cannot grow further.
  static const _maxScale = 1.2;

  late DateTime _chosen = widget.initial;

  @override
  Widget build(BuildContext context) => SheetBody(
    title: widget.title,
    children: [
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: CalendarDatePicker(
          initialDate: _chosen,
          currentDate: widget.firstDay,
          firstDate: widget.firstDay,
          lastDate: widget.lastDay,
          onDateChanged: (day) => _chosen = day,
        ),
      ),
      const SizedBox(height: AppSpacing.medium),
      WeCanButton(
        label: widget.doneLabel,
        onPressed: () => Navigator.of(context).pop(_chosen),
      ),
    ],
  );
}
