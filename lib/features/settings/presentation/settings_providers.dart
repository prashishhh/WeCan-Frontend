import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/settings/domain/settings_summary.dart';

/// How the settings stand. The app puts it together from the features they
/// belong to; without that the page only names them.
final settingsSummaryProvider = Provider.autoDispose<SettingsSummary>(
  (ref) => const SettingsSummary(),
);
