import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/provider_handoff.dart';
import 'package:we_can/features/registration/presentation/handoff/provider_handoff_screen.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

import 'fake_registration_repository.dart';

void main() {
  const handoff = ProviderHandoff(
    code: 'r1',
    verifier: 'v1',
    provider: IdentityProvider.google,
  );
  late FakeRegistrationRepository repository;
  late List<String> steps;
  late int back;

  setUp(() {
    repository = FakeRegistrationRepository();
    steps = [];
    back = 0;
  });

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProviderHandoffScreen(
            handoff: handoff,
            onContinue: steps.add,
            onBack: () => back++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return ProviderScope.containerOf(
      tester.element(find.byType(ProviderHandoffScreen)),
    );
  }

  testWidgets('continues at the named step, without a password', (
    tester,
  ) async {
    repository.handoffResults.add('resumeRegistration');
    final container = await pump(tester);
    expect(repository.handoffs, [handoff]);
    expect(steps, ['resumeRegistration']);
    final origin = container.read(signUpOriginProvider);
    expect(origin.withProvider, isTrue);
    expect(origin.provider, IdentityProvider.google);
    expect(origin.contact, isNull);
  });

  testWidgets('an expired code can only start again', (tester) async {
    repository.handoffResults.add(
      const AppException(
        AppFailure.validation,
        statusCode: 400,
        code: 'invalid_or_expired_code',
      ),
    );
    await pump(tester);
    expect(find.textContaining('That took too long'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.tap(find.text('Back'));
    expect(back, 1);
    expect(steps, isEmpty);
  });

  testWidgets('a lost connection can be retried', (tester) async {
    repository.handoffResults.addAll([
      const AppException(AppFailure.networkUnavailable),
      'personalDetails',
    ]);
    await pump(tester);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(steps, ['personalDetails']);
  });
}
