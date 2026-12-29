import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Which alerts the person wants on their phones.
final alertSettingsProvider =
    AsyncNotifierProvider.autoDispose<AlertSettingsController, AlertSettings>(
      AlertSettingsController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class AlertSettingsController extends _SavedAtOnce<AlertSettings> {
  @override
  Future<AlertSettings> load() => ref.read(alertRepositoryProvider).settings();

  @override
  Future<void> Function(AlertSettings value) sender() =>
      ref.read(alertRepositoryProvider).saveSettings;
}

/// When the person's phones stay silent.
final quietHoursProvider =
    AsyncNotifierProvider.autoDispose<QuietHoursController, QuietHours>(
      QuietHoursController.new,
      retry: (_, _) => null,
    );

class QuietHoursController extends _SavedAtOnce<QuietHours> {
  @override
  Future<QuietHours> load() => ref.read(alertRepositoryProvider).quietHours();

  @override
  Future<void> Function(QuietHours value) sender() =>
      ref.read(alertRepositoryProvider).saveQuietHours;
}

/// Something that shows a change at once and saves it behind it. The backend
/// takes it as a whole, so of several quick changes only the last one still
/// has to be sent, and they never overtake each other.
abstract class _SavedAtOnce<T extends Object> extends AsyncNotifier<T> {
  Future<T> load();

  /// What sends a value. It must not need [ref] any more, because the page can
  /// close while a change is on its way.
  Future<void> Function(T value) sender();

  /// What the backend has.
  late T _saved;
  late T _wanted;
  var _isSending = false;

  @override
  Future<T> build() async => _saved = await load();

  /// Shows and saves [value]. Throws an [AppException] when it was not
  /// saved, and shows again what the backend has.
  Future<void> save(T value) async {
    state = AsyncData(value);
    _wanted = value;
    if (_isSending) return;
    _isSending = true;
    final send = sender();
    try {
      while (!identical(_wanted, _saved)) {
        final next = _wanted;
        await send(next);
        _saved = next;
      }
    } on AppException {
      if (ref.mounted) state = AsyncData(_saved);
      rethrow;
    } finally {
      _isSending = false;
    }
  }
}
