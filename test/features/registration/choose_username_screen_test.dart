import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/username/choose_username_screen.dart';

import 'fake_registration_repository.dart';

void main() {
  late FakeRegistrationRepository repository;
  late List<String> saved;
  late int stepRequired;
  late int expired;

  setUp(() {
    repository = FakeRegistrationRepository()
      ..suggestionResults.add(['alexmorgan', 'alex.morgan', 'alex_morgan7']);
    saved = [];
    stepRequired = 0;
    expired = 0;
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => tester.binding.clock.now()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChooseUsernameScreen(
            onBack: () {},
            onSaved: saved.add,
            onStepRequired: () => stepRequired++,
            onSessionExpired: () => expired++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Finder continueButton() => find.widgetWithText(FilledButton, 'Continue');
  bool canContinue(WidgetTester tester) =>
      tester.widget<FilledButton>(continueButton()).onPressed != null;

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  Future<void> waitForCheck(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets('shows the step, the @ field and the suggestions', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.text('Pick a username'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
    expect(find.text('@'), findsOneWidget);
    expect(find.text('@alex.morgan'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    expect(field.textCapitalization, TextCapitalization.none);
    expect(canContinue(tester), isFalse);
  });

  testWidgets('checks 400 ms after typing stops and allows Continue', (
    tester,
  ) async {
    repository.checkResults.add(UsernameAvailability.available);
    await pumpScreen(tester);
    await type(tester, 'Pra');
    await type(tester, 'Prashish');
    expect(find.text('Checking…'), findsOneWidget);
    expect(repository.checkedNames, isEmpty);

    await waitForCheck(tester);
    // Only the last value is checked, in lower case.
    expect(repository.checkedNames, ['prashish']);
    expect(find.text('@prashish is available'), findsOneWidget);
    expect(canContinue(tester), isTrue);

    repository.saveResults.add('consents');
    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(repository.savedNames, ['prashish']);
    expect(saved, ['consents']);
  });

  testWidgets('a name saved earlier is filled in and checked again', (
    tester,
  ) async {
    repository
      ..savedProgress = const RegistrationProgress(
        nextStep: 'consents',
        username: 'sam.lee',
      )
      ..checkResults.add(UsernameAvailability.available);
    await pumpScreen(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('sam.lee'), findsOneWidget);
    expect(repository.checkedNames, ['sam.lee']);
  });

  testWidgets('rules are explained on the device without a request', (
    tester,
  ) async {
    await pumpScreen(tester);
    for (final (input, message) in [
      ('ab', 'Use at least 3 characters.'),
      ('.alex', "A period can't be first or last."),
      ('al..ex', 'Use only one period in a row.'),
      ('al-ex', 'Use only letters, numbers, _ and .'),
    ]) {
      await type(tester, input);
      await waitForCheck(tester);
      expect(find.text(message), findsOneWidget, reason: input);
    }
    expect(repository.checkedNames, isEmpty);
    expect(canContinue(tester), isFalse);
  });

  testWidgets('taken and refused names are explained', (tester) async {
    repository.checkResults.addAll([
      UsernameAvailability.taken,
      UsernameAvailability.notAllowed,
    ]);
    await pumpScreen(tester);
    await type(tester, 'taken');
    await waitForCheck(tester);
    expect(find.text('Already taken'), findsOneWidget);
    await type(tester, 'admin');
    await waitForCheck(tester);
    expect(find.text("This username isn't allowed"), findsOneWidget);
    expect(canContinue(tester), isFalse);
  });

  testWidgets('a suggestion fills the field and is checked', (tester) async {
    repository.checkResults.add(UsernameAvailability.available);
    await pumpScreen(tester);
    await tester.tap(find.text('@alex.morgan'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'alex.morgan',
    );
    await waitForCheck(tester);
    expect(find.text('@alex.morgan is available'), findsOneWidget);
  });

  testWidgets('a name taken meanwhile asks for another and refreshes', (
    tester,
  ) async {
    repository
      ..checkResults.add(UsernameAvailability.available)
      ..saveResults.add(
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'username_unavailable',
        ),
      )
      ..suggestionResults.add(['alex.m']);
    await pumpScreen(tester);
    await type(tester, 'prashish');
    await waitForCheck(tester);
    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(find.text('Just taken, pick another'), findsOneWidget);
    expect(find.text('@alex.m'), findsOneWidget);
    expect(canContinue(tester), isFalse);
  });

  testWidgets('too many checks pause and check again later', (tester) async {
    repository.checkResults.addAll([
      const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        retryAfter: Duration(seconds: 3),
      ),
      UsernameAvailability.available,
    ]);
    await pumpScreen(tester);
    await type(tester, 'prashish');
    await waitForCheck(tester);
    expect(find.text('Too many checks, wait a moment'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    expect(repository.checkedNames, ['prashish', 'prashish']);
    expect(find.text('@prashish is available'), findsOneWidget);
  });

  testWidgets('an expired token or missing details end the step', (
    tester,
  ) async {
    repository.checkResults.addAll([
      const AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'step_required',
      ),
      const AppException(AppFailure.unauthorized, statusCode: 401),
    ]);
    await pumpScreen(tester);
    await type(tester, 'prashish');
    await waitForCheck(tester);
    expect(stepRequired, 1);
    await type(tester, 'prashish2');
    await waitForCheck(tester);
    expect(expired, 1);
  });

  test('username rules match the backend', () {
    expect(UsernameRules.check('alex.morgan_7'), isNull);
    expect(UsernameRules.check('ab'), UsernameRule.tooShort);
    expect(UsernameRules.check('a' * 31), UsernameRule.tooLong);
    expect(UsernameRules.check('Alex'), UsernameRule.invalidCharacter);
    expect(UsernameRules.check('alex.'), UsernameRule.periodAtEdge);
    expect(UsernameRules.check('a..b'), UsernameRule.consecutivePeriods);
  });
}
