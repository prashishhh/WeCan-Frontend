import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/sign_up_review.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/review/sign_up_review_screen.dart';

import 'fake_registration_repository.dart';

void main() {
  late FakeRegistrationRepository repository;
  late List<String> calls;

  setUp(() {
    repository = FakeRegistrationRepository();
    calls = [];
  });

  Future<void> pump(
    WidgetTester tester, [
    SignUpReviewStatus status = SignUpReviewStatus.notRequested,
  ]) async {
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
          home: SignUpReviewScreen(
            status: status,
            onBack: () => calls.add('back'),
            onDone: () => calls.add('done'),
            onNotNeeded: () => calls.add('notNeeded'),
            onSessionExpired: () => calls.add('expired'),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final button = find.widgetWithText(FilledButton, 'Send to our team');

  Future<void> send(WidgetTester tester) async {
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('sends a trimmed message and confirms it', (tester) async {
    repository.reviewResults.add(true);
    await pump(tester);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  This number is new.  ');
    await tester.pump();
    await send(tester);
    expect(repository.explanations, ['This number is new.']);
    expect(find.text('Our team has your request'), findsOneWidget);
    await tester.tap(find.text('Done'));
    expect(calls, ['done']);
  });

  testWidgets('a lost connection keeps the message for another try', (
    tester,
  ) async {
    repository.reviewResults.addAll([
      const AppException(AppFailure.networkUnavailable),
      const AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'review_refused',
      ),
    ]);
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await send(tester);
    expect(find.text('Hello'), findsOneWidget);
    await send(tester);
    expect(find.text("We can't open this account"), findsOneWidget);
  });

  testWidgets('leaves when no review is needed or the token expired', (
    tester,
  ) async {
    repository.reviewResults.addAll([
      const AppException(
        AppFailure.unexpected,
        statusCode: 409,
        code: 'review_not_needed',
      ),
      const AppException(AppFailure.unauthorized, statusCode: 401),
    ]);
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await send(tester);
    await send(tester);
    expect(calls, ['notNeeded', 'expired']);
  });

  testWidgets('a waiting request is shown without asking again', (
    tester,
  ) async {
    await pump(tester, SignUpReviewStatus.waiting);
    expect(find.text('Our team has your request'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
