import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock_text.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/word_row.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/settings/domain/settings_summary.dart';
import 'package:we_can/features/settings/presentation/settings_providers.dart';

/// The parts of the settings.
enum SettingsGroup { alerts, privacy, signIn, help, leave }

/// The five groups of settings, each with how it stands. The words are
/// there at once and without a connection, so that help and the way out
/// never have to load.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({required this.onOpen, required this.onBack, super.key});

  final ValueChanged<SettingsGroup> onOpen;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final summary = ref.watch(settingsSummaryProvider);
    return AskPage(
      isStep: true,
      onBack: onBack,
      children: [
        for (final group in SettingsGroup.values)
          WordRow(
            word: switch (group) {
              SettingsGroup.alerts => strings.settingsAlerts,
              SettingsGroup.privacy => strings.settingsPrivacy,
              SettingsGroup.signIn => strings.settingsSignIn,
              SettingsGroup.help => strings.settingsHelp,
              SettingsGroup.leave => strings.settingsLeave,
            },
            line: switch (group) {
              SettingsGroup.alerts => _alerts(context, summary, strings),
              SettingsGroup.privacy => switch (summary.isVisible) {
                null => strings.settingsPrivacyHint,
                true => strings.settingsVisible,
                false => strings.settingsHidden,
              },
              SettingsGroup.signIn => _ways(summary.methods, strings),
              SettingsGroup.help => strings.settingsHelpHint,
              SettingsGroup.leave => strings.settingsLeaveHint,
            },
            tone: group == SettingsGroup.leave ? WordTone.quiet : WordTone.main,
            onTap: () => onOpen(group),
          ),
      ],
    );
  }

  static String _alerts(
    BuildContext context,
    SettingsSummary summary,
    AppLocalizations strings,
  ) {
    final alerts = summary.alerts;
    if (alerts == null) return strings.settingsAlertsHint;
    if (!AlertGroup.values.any(alerts.wants)) return strings.settingsOff;
    final hours = summary.quietHours;
    if (hours == null || !hours.isOn) return strings.settingsOn;
    return strings.settingsOnSilent(
      clockText(
        context,
        hour: hours.from.hour,
        minute: hours.from.minute,
        isShort: true,
      ),
    );
  }

  static String _ways(SignInMethods? methods, AppLocalizations strings) =>
      switch ([
        if (methods?.hasPassword ?? false) strings.wayPassword,
        for (final provider in methods?.providers ?? const <IdentityProvider>[])
          strings.wayProvider(provider.name),
      ]) {
        [final one] => one,
        [final first, final second] => strings.waysTwo(first, second),
        [final first, final second, final third] => strings.waysThree(
          first,
          second,
          third,
        ),
        _ => strings.settingsSignInHint,
      };
}
