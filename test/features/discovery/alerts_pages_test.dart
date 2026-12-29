import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/alert_repository.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/discovery/presentation/alerts/alerts_page.dart';
import 'package:we_can/features/discovery/presentation/alerts/quiet_hours_page.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

import 'page_harness.dart';

final class _Alerts implements AlertRepository {
  AlertSettings kept = AlertSettings.all;
  QuietHours hours = QuietHours.suggested;
  AppException? failure;

  /// Holds each change back until a test lets it go.
  Completer<void>? gate;
  final sent = <Object>[];

  Future<void> _send(Object what) async {
    sent.add(what);
    await gate?.future;
    if (failure case final failure?) throw failure;
  }

  @override
  Future<AlertSettings> settings() async =>
      failure == null ? kept : throw failure!;

  @override
  Future<void> saveSettings(AlertSettings settings) async {
    await _send(settings);
    kept = settings;
  }

  @override
  Future<QuietHours> quietHours() async =>
      failure == null ? hours : throw failure!;

  @override
  Future<void> saveQuietHours(QuietHours hours) async {
    await _send(hours);
    this.hours = hours;
  }
}

void main() {
  late _Alerts alerts;
  late List<String> events;

  setUpAll(loadFonts);
  setUp(() {
    alerts = _Alerts();
    events = [];
  });

  VoidCallback note(String what) =>
      () => events.add(what);

  Widget page() => AlertsPage(
    onQuietHours: note('quiet'),
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );
  Widget quiet() =>
      QuietHoursPage(onBack: note('back'), onSessionEnded: note('ended'));

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [alertRepositoryProvider.overrideWithValue(alerts)],
  );

  const failed = 'That was not saved. Try again.';
  bool isOn(WidgetTester tester, String word) => tester
      .getSemantics(find.text(word))
      .getSemanticsData()
      .flagsCollection
      .isSelected
      .toBoolOrNull()!;

  checkLooks({
    'alerts': page,
    'quiet hours': quiet,
    'quiet hours that are on': () {
      alerts.hours = QuietHours.suggested.copyWith(isOn: true);
      return quiet();
    },
    noConnection: () {
      alerts.failure = const AppException(AppFailure.networkUnavailable);
      return page();
    },
  }, show);

  group('alerts', () {
    testWidgets('are switched one by one', (tester) async {
      await show(tester, page());
      expect(isOn(tester, 'Messages'), isTrue);
      await press(tester, find.text('Messages'));
      expect(isOn(tester, 'Messages'), isFalse);
      expect(alerts.kept.wants(AlertGroup.messages), isFalse);
      expect(alerts.kept.wants(AlertGroup.requests), isTrue);
      await press(tester, find.text('Quiet hours'));
      expect(events, ['quiet']);
    });

    testWidgets('send only the last of several quick changes', (tester) async {
      await show(tester, page());
      alerts.gate = Completer();
      for (final word in ['Messages', 'Requests', 'Reminders']) {
        await tester.tap(find.text(word));
        await tester.pump();
      }
      expect(alerts.sent, hasLength(1));
      alerts.gate!.complete();
      await tester.pumpAndSettle();
      expect(alerts.sent, hasLength(2));
      expect(alerts.kept.wanted, {
        AlertGroup.invitations,
        AlertGroup.answers,
        AlertGroup.changes,
      });
    });

    testWidgets('show what is kept when saving fails', (tester) async {
      await show(tester, page());
      alerts.failure = const AppException(AppFailure.networkUnavailable);
      await press(tester, find.text('Messages'));
      expect(find.text(failed), findsOneWidget);
      expect(isOn(tester, 'Messages'), isTrue);
    });

    testWidgets('are saved even when the page closes', (tester) async {
      await show(tester, page());
      alerts.gate = Completer();
      await tester.tap(find.text('Messages'));
      await tester.tap(find.text('Requests'));
      await tester.pump();
      await show(tester, const SizedBox());
      alerts.gate!.complete();
      await tester.pumpAndSettle();
      expect(alerts.kept.wants(AlertGroup.requests), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('end with the session', (tester) async {
      await show(tester, page());
      alerts.failure = const AppException(AppFailure.unauthorized);
      await press(tester, find.text('Messages'));
      expect(events, ['ended']);
    });
  });

  group('quiet hours', () {
    testWidgets('show their times once they are on', (tester) async {
      await show(tester, quiet());
      expect(find.text('10:00 PM'), findsNothing);
      await press(tester, find.byType(Switch));
      expect(alerts.hours.isOn, isTrue);
      expect(find.text('10:00 PM'), findsOneWidget);
      expect(find.text('7:00 AM'), findsOneWidget);
    });

    testWidgets('keep the time that was chosen', (tester) async {
      alerts.hours = QuietHours.suggested.copyWith(isOn: true);
      await show(tester, quiet());
      await press(tester, find.text('10:00 PM'));
      expect(find.text('Silent from'), findsOneWidget);
      await tester.drag(find.text('10').last, const Offset(0, 80));
      await tester.pumpAndSettle();
      await press(tester, find.text('Done'));
      expect(alerts.hours.from, isNot((hour: 22, minute: 0)));
      expect(alerts.hours.until, (hour: 7, minute: 0));
      expect(alerts.hours.timeZone, 'Asia/Kathmandu');
    });

    testWidgets('refuse two equal times', (tester) async {
      alerts.hours = const QuietHours(
        isOn: true,
        from: (hour: 7, minute: 0),
        until: (hour: 7, minute: 0),
        timeZone: 'Asia/Kathmandu',
      );
      await show(tester, quiet());
      await press(tester, find.text('7:00 AM').first);
      await press(tester, find.text('Done'));
      expect(find.text('Choose two different times.'), findsOneWidget);
      expect(alerts.sent, isEmpty);
    });
  });
}
