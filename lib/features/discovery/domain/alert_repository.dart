import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';

/// Which alerts reach the person's phones, and when they stay silent.
///
/// Failures are thrown as `AppException`. Both are saved as a whole.
abstract interface class AlertRepository {
  Future<AlertSettings> settings();
  Future<void> saveSettings(AlertSettings settings);

  Future<QuietHours> quietHours();
  Future<void> saveQuietHours(QuietHours hours);
}
