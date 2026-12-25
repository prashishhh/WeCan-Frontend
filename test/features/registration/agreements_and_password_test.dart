import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';
import 'package:we_can/features/registration/domain/registration_document.dart';
import 'package:we_can/features/registration/presentation/agreements/agreements_screen.dart';
import 'package:we_can/features/registration/presentation/password/create_password_screen.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/registration_step_outcome.dart';

import 'fake_registration_repository.dart';

final class _Opener implements ExternalLinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }
}

final _terms = RegistrationDocument(
  id: 'terms-1',
  type: DocumentType.terms,
  version: '3',
  url: Uri.parse('https://we-can.test/terms'),
  requiredAction: ConsentAction.accept,
);
final _privacy = RegistrationDocument(
  id: 'privacy-1',
  type: DocumentType.privacy,
  version: '2',
  url: Uri.parse('https://we-can.test/privacy'),
  requiredAction: ConsentAction.acknowledge,
);
final _marketing = RegistrationDocument(
  id: 'marketing-1',
  type: DocumentType.marketing,
  version: '1',
  url: Uri.parse('https://we-can.test/marketing'),
);

void main() {
  late FakeRegistrationRepository repository;
  late _Opener opener;
  late List<String> nextSteps;
  late List<RegistrationDetour> detours;
  late int created;
  late int agreementsChanged;

  setUp(() {
    repository = FakeRegistrationRepository();
    opener = _Opener();
    nextSteps = [];
    detours = [];
    created = 0;
    agreementsChanged = 0;
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(repository),
          externalLinkOpenerProvider.overrideWithValue(opener),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Widget agreements() => AgreementsScreen(
    onBack: () {},
    onSaved: nextSteps.add,
    onDetour: detours.add,
  );

  Widget password() => CreatePasswordScreen(
    onBack: () {},
    onCreated: () => created++,
    onAgreementsChanged: () => agreementsChanged++,
    onDetour: detours.add,
  );

  bool enabled(WidgetTester tester, String label) =>
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, label))
          .onPressed !=
      null;

  group('Agreements', () {
    testWidgets('nothing is ticked; both required rows enable Continue', (
      tester,
    ) async {
      repository
        ..documentResults.add([_terms, _privacy, _marketing])
        ..consentResults.add('complete');
      await pump(tester, agreements());
      expect(find.text('Agreements'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 3 of 4'), findsOneWidget);
      expect(enabled(tester, 'Continue'), isFalse);

      await tester.tap(find.text('I accept the Terms of Service'));
      await tester.pump();
      expect(enabled(tester, 'Continue'), isFalse);
      await tester.tap(find.text('I have read the Privacy Policy'));
      await tester.pump();
      expect(enabled(tester, 'Continue'), isTrue);

      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pump();
      await tester.pump();
      final sent = {
        for (final d in repository.savedDecisions.single)
          d.document.id: d.action,
      };
      expect(sent, {
        'terms-1': ConsentAction.accept,
        'privacy-1': ConsentAction.acknowledge,
        // Marketing was left off, so it is declined explicitly.
        'marketing-1': ConsentAction.decline,
      });
      expect(nextSteps, ['complete']);
    });

    testWidgets('Read opens the document', (tester) async {
      repository.documentResults.add([_terms, _privacy]);
      await pump(tester, agreements());
      await tester.tap(find.text('Read').first);
      await tester.pump();
      expect(opener.opened, [_terms.url]);
    });

    testWidgets('an outdated agreement reloads the list', (tester) async {
      final newTerms = RegistrationDocument(
        id: 'terms-2',
        type: DocumentType.terms,
        version: '4',
        url: _terms.url,
        requiredAction: ConsentAction.accept,
      );
      repository
        ..documentResults.addAll([
          [_terms, _privacy],
          [newTerms, _privacy],
        ])
        ..consentResults.add(
          const AppException(
            AppFailure.unexpected,
            statusCode: 409,
            code: 'consent_outdated',
          ),
        );
      await pump(tester, agreements());
      await tester.tap(find.text('I accept the Terms of Service'));
      await tester.tap(find.text('I have read the Privacy Policy'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(
        find.text('An agreement was just updated. Please review it again.'),
        findsOneWidget,
      );
      // The new terms need a fresh tick; privacy keeps its own.
      expect(enabled(tester, 'Continue'), isFalse);
    });

    testWidgets('an expired token sends sign-up back to the start', (
      tester,
    ) async {
      repository.documentResults.add(
        const AppException(AppFailure.unauthorized, statusCode: 401),
      );
      await pump(tester, agreements());
      expect(detours, [RegistrationDetour.sessionExpired]);
    });
  });

  group('Create password', () {
    testWidgets('15 characters enable Create account', (tester) async {
      repository.completeResults.add('ok');
      await pump(tester, password());
      expect(find.text('Create a password'), findsOneWidget);
      expect(find.bySemanticsLabel('Step 4 of 4'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'short');
      await tester.pump();
      expect(enabled(tester, 'Create account'), isFalse);

      await tester.enterText(find.byType(TextField), 'river stone lamp');
      await tester.pump();
      expect(enabled(tester, 'Create account'), isTrue);
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      await tester.pump();
      expect(repository.passwords, ['river stone lamp']);
      expect(created, 1);
    });

    testWidgets('the password is hidden until shown', (tester) async {
      await pump(tester, password());
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue,
      );
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse,
      );
    });

    testWidgets('server answers are explained or redirect', (tester) async {
      repository.completeResults.addAll([
        const AppException(
          AppFailure.validation,
          statusCode: 400,
          code: 'password_blocked',
        ),
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'consent_outdated',
        ),
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'username_unavailable',
        ),
        const AppException(
          AppFailure.unexpected,
          statusCode: 409,
          code: 'identity_conflict',
        ),
      ]);
      await pump(tester, password());
      await tester.enterText(find.byType(TextField), 'password123456789');
      await tester.pump();

      Future<void> submit() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
        await tester.pump();
        await tester.pump();
      }

      await submit();
      expect(
        find.text('This password is too common. Try a longer phrase.'),
        findsOneWidget,
      );
      await submit();
      expect(agreementsChanged, 1);
      await submit();
      await submit();
      expect(detours, [
        RegistrationDetour.username,
        RegistrationDetour.accountExists,
      ]);
    });

    test('length matches the server', () {
      expect(PasswordRules.hasValidLength('a' * 14), isFalse);
      expect(PasswordRules.hasValidLength('a' * 15), isTrue);
      expect(PasswordRules.hasValidLength('a' * 129), isFalse);
    });
  });
}
