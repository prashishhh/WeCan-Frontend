import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';

/// Asks for a time with the wheels known from iPhone, the same on Android.
/// With [firstDay] and [lastDay] it asks for the day as well.
///
/// Every value is the date and time on a clock, without a time zone. The
/// result is null when the sheet is closed without a choice.
Future<DateTime?> showTimeSheet(
  BuildContext context, {
  required String title,
  required String doneLabel,
  required DateTime initial,
  DateTime? firstDay,
  DateTime? lastDay,
}) => showAppSheet<DateTime>(
  context,
  builder: (context) => _TimeSheet(
    title: title,
    doneLabel: doneLabel,
    initial: initial,
    firstDay: firstDay,
    lastDay: lastDay,
  ),
);

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({
    required this.title,
    required this.doneLabel,
    required this.initial,
    required this.firstDay,
    required this.lastDay,
  });

  final String title;
  final String doneLabel;
  final DateTime initial;
  final DateTime? firstDay;
  final DateTime? lastDay;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  static const _minutes = 5;
  static const _height = 216.0;
  static const _maxScale = 1.3;

  late DateTime _chosen = _plain(widget.initial);

  /// The wheels work with values without a time zone, on full steps.
  static DateTime _plain(DateTime time) => DateTime(
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute ~/ _minutes * _minutes,
  );

  @override
  Widget build(BuildContext context) {
    final withDay = widget.firstDay != null;
    return SheetBody(
      title: widget.title,
      children: [
        SizedBox(
          height: _height,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: Theme.of(context).brightness,
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: AppTypography.title3.style(
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              child: CupertinoDatePicker(
                mode: withDay
                    ? CupertinoDatePickerMode.dateAndTime
                    : CupertinoDatePickerMode.time,
                initialDateTime: _chosen,
                minimumDate: _edge(widget.firstDay, isFirst: true),
                maximumDate: _edge(widget.lastDay, isFirst: false),
                minuteInterval: _minutes,
                onDateTimeChanged: (time) => _chosen = time,
              ),
            ),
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

  /// The wheels refuse to start outside their own range.
  DateTime? _edge(DateTime? day, {required bool isFirst}) {
    if (day == null) return null;
    final edge = isFirst
        ? DateTime(day.year, day.month, day.day)
        : DateTime(day.year, day.month, day.day, 23, 55);
    final isOutside = isFirst ? edge.isAfter(_chosen) : edge.isBefore(_chosen);
    return isOutside ? _chosen : edge;
  }
}
