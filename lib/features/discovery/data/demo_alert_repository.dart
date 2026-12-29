import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/alert_repository.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';

/// Keeps the choices until the app closes. No alert is sent.
final class DemoAlertRepository implements AlertRepository {
  DemoAlertRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;
  AlertSettings _settings = AlertSettings.all;
  QuietHours _hours = QuietHours.suggested;

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  @override
  Future<AlertSettings> settings() async {
    await _wait();
    return _settings;
  }

  @override
  Future<void> saveSettings(AlertSettings settings) async {
    await _wait();
    _settings = settings;
  }

  @override
  Future<QuietHours> quietHours() async {
    await _wait();
    return _hours;
  }

  @override
  Future<void> saveQuietHours(QuietHours hours) async {
    await _wait();
    _hours = hours;
  }
}
