import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/start/start_registration_page.dart';
import 'package:we_can/features/registration/presentation/verify/verify_code_args.dart';

import 'fake_registration_repository.dart';

/// Lets transitions finish while the wordmark keeps moving.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeRegistrationRepository repository;
  late List<VerifyCodeArgs> opened;

  setUp(() {
    repository = FakeRegistrationRepository();
    opened = [];
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StartRegistrationPage(
            onCodeSent: opened.add,
            onSignIn: (_) {},
            onProvider: (_) {},
          ),
        ),
      ),
    );
    await _settle(tester);
  }

  Finder create() => find.widgetWithText(FilledButton, 'Create account');

  testWidgets('Create account sends the code and opens Verify code', (
    tester,
  ) async {
    repository.startResults.add(delivery());
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await tester.tap(create());
    await _settle(tester);
    expect(repository.startKeys, hasLength(1));
    expect(opened.single.destination, '+9779841234567');
    expect(opened.single.delivery.registrationId, 'reg-1');
  });

  testWidgets('a failed tap shows why, and retrying reuses its key', (
    tester,
  ) async {
    repository.startResults.addAll([
      const AppException(AppFailure.networkUnavailable),
      delivery(),
    ]);
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await tester.tap(create());
    await _settle(tester);
    expect(
      find.text("Couldn't connect. Check your connection and try again."),
      findsOneWidget,
    );
    expect(opened, isEmpty);

    await tester.tap(create());
    await _settle(tester);
    expect(repository.startKeys, hasLength(2));
    expect(repository.startKeys.first, repository.startKeys.last);
    expect(opened, hasLength(1));
  });

  testWidgets('a refused number gets a new key once it is changed', (
    tester,
  ) async {
    repository.startResults.addAll([
      const AppException(AppFailure.validation, statusCode: 400),
      delivery(),
    ]);
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), '9841234567');
    await tester.pump();
    await tester.tap(create());
    await _settle(tester);
    expect(
      find.text('Check the number or email and try again.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '9851234567');
    await tester.pump();
    expect(find.text('Check the number or email and try again.'), findsNothing);
    await tester.tap(create());
    await _settle(tester);
    expect(repository.startKeys.toSet(), hasLength(2));
  });
}
