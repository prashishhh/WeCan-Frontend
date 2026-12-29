import 'package:intl/intl.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/login/domain/device_session.dart';

/// What the backend calls a device it does not know.
const _unknown = 'Other device';

/// The device in the person's hand, such as "This iPhone".
String thisDeviceText(DeviceSession device, AppLocalizations strings) =>
    device.device == _unknown
    ? strings.deviceThisOther
    : strings.deviceThis(device.device);

/// A device inside a sentence, after "the".
String deviceInSentence(DeviceSession device) =>
    device.device == _unknown ? _unknown.toLowerCase() : device.device;

String deviceSignedInText(DeviceSession device, AppLocalizations strings) =>
    strings.deviceSignedIn(_date(device.signedInAt, strings));

String deviceUsedText(
  DeviceSession device,
  AppLocalizations strings, {
  required DateTime now,
}) {
  final days = NepalTime.dayOf(now)
      .difference(NepalTime.dayOf(device.lastUsedAt))
      .inDays;
  return switch (days) {
    <= 0 => strings.deviceUsedToday,
    1 => strings.deviceUsedYesterday,
    _ => strings.deviceUsedOn(_date(device.lastUsedAt, strings)),
  };
}

String _date(DateTime moment, AppLocalizations strings) =>
    DateFormat('d MMMM', strings.localeName).format(NepalTime.of(moment));
