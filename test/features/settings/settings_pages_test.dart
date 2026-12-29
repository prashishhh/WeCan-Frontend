import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/links/contact_opener.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/settings/domain/settings_summary.dart';
import 'package:we_can/features/settings/presentation/help/help_page.dart';
import 'package:we_can/features/settings/presentation/help/helplines_page.dart';
import 'package:we_can/features/settings/presentation/help/meeting_page.dart';
import 'package:we_can/features/settings/presentation/help/reporting_page.dart';
import 'package:we_can/features/settings/presentation/leave/leave_page.dart';
import 'package:we_can/features/settings/presentation/settings_page.dart';
import 'package:we_can/features/settings/presentation/settings_providers.dart';

import '../discovery/page_harness.dart';

final class _Contacts implements ContactOpener {
  final opened = <String>[];
  var works = true;

  @override
  Future<bool> call(String number) async {
    opened.add(number);
    return works;
  }

  @override
  Future<bool> write(String address) => call(address);
}

void main() {
  late SettingsSummary summary;
  late _Contacts contacts;
  late List<Object> events;

  setUpAll(loadFonts);
  setUp(() {
    summary = const SettingsSummary();
    contacts = _Contacts();
    events = [];
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Widget settings() => SettingsPage(onOpen: events.add, onBack: note('back'));
  Widget help() => HelpPage(onOpen: events.add, onBack: note('back'));
  Widget helplines() => HelplinesPage(onBack: note('back'));
  Widget leave() => LeavePage(
    onSignOut: () async => events.add('sign out'),
    onBreak: note('break'),
    onDelete: note('delete'),
    onBack: note('back'),
  );

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [
      settingsSummaryProvider.overrideWith((ref) => summary),
      contactOpenerProvider.overrideWithValue(contacts),
      appConfigProvider.overrideWithValue(AppConfig.fromValues()),
    ],
  );

  checkLooks({
    'the settings': settings,
    'help': help,
    'the helplines': helplines,
    'meeting someone': () => MeetingPage(onBack: note('back')),
    'how to report': () => ReportingPage(onBack: note('back')),
    'leaving': leave,
  }, show);

  group('the settings', () {
    testWidgets('lead on, also when nothing could be read', (tester) async {
      await show(tester, settings());
      expect(find.text('Who can find you'), findsOneWidget);
      for (final word in ['Alerts', 'Privacy', 'Sign-in', 'Help', 'Leave']) {
        await press(tester, find.text(word));
      }
      expect(events, SettingsGroup.values);
    });

    testWidgets('say how they stand', (tester) async {
      summary = SettingsSummary(
        alerts: AlertSettings.all,
        quietHours: QuietHours.suggested.copyWith(isOn: true),
        isVisible: false,
        methods: const SignInMethods(
          hasPassword: true,
          providers: [IdentityProvider.google],
        ),
      );
      await show(tester, settings());
      expect(find.text('On, silent from 10 PM'), findsOneWidget);
      expect(find.text('You are hidden'), findsOneWidget);
      expect(find.text('Password and Google'), findsOneWidget);
    });

    testWidgets('say when every alert is off', (tester) async {
      summary = const SettingsSummary(alerts: AlertSettings({}));
      await show(tester, settings());
      expect(find.text('Off'), findsOneWidget);
    });
  });

  group('help', () {
    testWidgets('calls the police and writes to us', (tester) async {
      await show(tester, help());
      await press(tester, find.text('Call the police'));
      await press(tester, find.text('Write to us'));
      expect(contacts.opened, ['100', AppConfig.fromValues().supportEmail]);
      await press(tester, find.text('Other helplines'));
      expect(events, [HelpPart.helplines]);
    });

    testWidgets('says the number where nothing can call', (tester) async {
      contacts.works = false;
      await show(tester, help());
      await press(tester, find.text('Call the police'));
      expect(find.text('Dial 100 in your phone app.'), findsOneWidget);
    });

    testWidgets('calls each helpline', (tester) async {
      await show(tester, helplines());
      for (var i = 0; i < 3; i++) {
        await press(tester, find.text('Call').at(i));
      }
      expect(contacts.opened, ['100', '1098', '1166']);
    });
  });

  testWidgets('leaving signs out only after a question', (tester) async {
    await show(tester, leave());
    await press(tester, find.text('Sign out'));
    await press(tester, find.text('Stay signed in'));
    expect(events, isEmpty);
    await press(tester, find.text('Sign out'));
    await press(tester, find.text('Sign out').last);
    await press(tester, find.text('Take a break'));
    await press(tester, find.text('Delete account'));
    expect(events, ['sign out', 'break', 'delete']);
  });
}
