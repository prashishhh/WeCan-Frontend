import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';

/// How the settings stand, in a few words each. Null is what could not be
/// read; the page then only says what is there.
final class SettingsSummary {
  const SettingsSummary({
    this.alerts,
    this.quietHours,
    this.isVisible,
    this.methods,
  });

  final AlertSettings? alerts;
  final QuietHours? quietHours;

  /// Whether others can find the person.
  final bool? isVisible;
  final SignInMethods? methods;
}
