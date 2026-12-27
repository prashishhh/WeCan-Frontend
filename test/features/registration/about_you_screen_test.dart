import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/domain/registration_progress.dart';
import 'package:we_can/features/registration/presentation/about/about_you_screen.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

import 'fake_registration_repository.dart';

void main() {
  late FakeRegistrationRepository repository;
  late List<String> saved;
  late int expired;
  late int ineligible;
  late int backs;

  setUp(() {
    repository = FakeRegistrationRepository();
    saved = [];
    expired = 0;
    ineligible = 0;
    backs = 0;
  });

  /// The screen thinks today is 25 December 2026.
  final today = DateTime.utc(2026, 12, 25, 9);

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => today),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AboutYouScreen(
            onBack: () => backs++,
            onSaved: saved.add,
            onSessionExpired: () => expired++,
            onIneligible: () => ineligible++,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder continueButton() => find.widgetWithText(FilledButton, 'Continue');
  bool canContinue(WidgetTester tester) =>
      tester.widget<FilledButton>(continueButton()).onPressed != null;

  Future<void> fillNames(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), ' Alex Morgan ');
    await tester.enterText(find.byType(TextField).at(1), 'Alex');
    await tester.pump();
  }

  /// Opens the wheels, which start at 1 January 25 years ago.
  Future<void> openWheels(WidgetTester tester) async {
    await tester.tap(find.text('Select your birth date'));
    await tester.pumpAndSettle();
  }

  testWidgets('step 1 asks for names and a birthday', (tester) async {
    await pumpScreen(tester);
    expect(find.text('About you'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    expect(backs, 1);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Display name'), findsOneWidget);
    expect(find.text('Date of birth'), findsOneWidget);
    expect(canContinue(tester), isFalse);
  });

  testWidgets('details saved earlier are filled in', (tester) async {
    repository
      ..savedProgress = RegistrationProgress(
        nextStep: 'username',
        details: PersonalDetails(
          fullName: 'Sam Lee',
          displayName: 'Sam',
          dateOfBirth: DateTime.utc(1995, 2, 18),
        ),
      )
      ..detailsResults.add('username');
    await pumpScreen(tester);
    await tester.pump();
    expect(find.text('Sam Lee'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    await tester.tap(continueButton());
    await tester.pump();
    expect(repository.savedDetails.single.dateOfBirthIso, '1995-02-18');
    expect(saved, ['username']);
  });

  testWidgets('the wheels pick a date and Continue saves trimmed names', (
    tester,
  ) async {
    repository.detailsResults.add('username');
    await pumpScreen(tester);
    await fillNames(tester);
    await openWheels(tester);
    expect(find.text('January 1, 2001'), findsOneWidget);
    expect(canContinue(tester), isTrue);

    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    final details = repository.savedDetails.single;
    expect(details.fullName, 'Alex Morgan');
    expect(details.displayName, 'Alex');
    expect(details.dateOfBirthIso, '2001-01-01');
    expect(saved, ['username']);
  });

  testWidgets('under 18 is stopped on the device', (tester) async {
    await pumpScreen(tester);
    await fillNames(tester);
    await openWheels(tester);
    // Scrolls the year wheel down to a recent year.
    await tester.drag(find.text('2001'), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(
      find.text('You need to be 18 or older to join WeCan.'),
      findsOneWidget,
    );
    expect(canContinue(tester), isFalse);
    expect(repository.savedDetails, isEmpty);
  });

  testWidgets('empty names are explained after leaving the field', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.byType(TextField).at(0));
    await tester.pump();
    await tester.tap(find.byType(TextField).at(1));
    await tester.pump();
    expect(find.text('Enter a name.'), findsOneWidget);
  });

  testWidgets('server answers are shown or end the step', (tester) async {
    repository.detailsResults.addAll([
      const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'name_not_allowed',
      ),
      const AppException(AppFailure.server, statusCode: 503),
      const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'age_ineligible',
      ),
      const AppException(AppFailure.unauthorized, statusCode: 401),
    ]);
    await pumpScreen(tester);
    await fillNames(tester);
    await openWheels(tester);

    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(
      find.text("This display name isn't allowed. Try another."),
      findsOneWidget,
    );

    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(
      find.text("Couldn't connect. Check your connection and try again."),
      findsOneWidget,
    );

    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(ineligible, 1);

    await tester.tap(continueButton());
    await tester.pump();
    await tester.pump();
    expect(expired, 1);
  });

  test('age is counted by calendar date, as on the server', () {
    final today = DateTime.utc(2026, 12, 25);
    expect(
      PersonalDetails.isOldEnough(DateTime.utc(2008, 12, 25), today),
      isTrue,
    );
    expect(
      PersonalDetails.isOldEnough(DateTime.utc(2008, 12, 26), today),
      isFalse,
    );
    // A 29 February birthday turns 18 on 1 March in a year without one.
    expect(
      PersonalDetails.isOldEnough(
        DateTime.utc(2008, 2, 29),
        DateTime.utc(2026, 2, 28),
      ),
      isFalse,
    );
    expect(
      PersonalDetails.isOldEnough(
        DateTime.utc(2008, 2, 29),
        DateTime.utc(2026, 3, 1),
      ),
      isTrue,
    );
    expect(
      PersonalDetails(
        fullName: 'Private Name',
        displayName: 'Sky',
        dateOfBirth: DateTime(2000, 2, 29),
      ).toString(),
      isNot(contains('Private')),
    );
  });
}
