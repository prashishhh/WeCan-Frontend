import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/presentation/alerts/alerts_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/settings/domain/settings_summary.dart';

/// Puts together how the settings stand from the features they belong to.
/// Each part fills in by itself; one that fails only leaves its line out.
SettingsSummary summarizeSettings(Ref ref) => SettingsSummary(
  alerts: ref.watch(alertSettingsProvider).value,
  quietHours: ref.watch(quietHoursProvider).value,
  isVisible: ref.watch(profileControllerProvider).value?.profile.isVisible,
  methods: ref.watch(signInMethodsProvider).value,
);
