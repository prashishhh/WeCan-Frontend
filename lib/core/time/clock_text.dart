import 'package:material_ui/material_ui.dart';

/// A time on the clock in words: "10:00 PM", or "22:00" when the phone uses
/// a 24-hour clock. With [isShort] a full hour is only "10 PM".
String clockText(
  BuildContext context, {
  required int hour,
  required int minute,
  bool isShort = false,
}) {
  final uses24 = MediaQuery.alwaysUse24HourFormatOf(context);
  final text = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: hour, minute: minute),
    alwaysUse24HourFormat: uses24,
  );
  return isShort && !uses24 && minute == 0
      ? text.replaceFirst(':00', '')
      : text;
}
